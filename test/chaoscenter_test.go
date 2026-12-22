package test

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"path/filepath"
	"strconv"

	metav1 "k8s.io/apimachinery/pkg/apis/meta/v1"
	"k8s.io/client-go/kubernetes"
)

const (
	litmusNamespace = "litmus"
	// The Secret the connect Job keeps the admin password in.
	litmusAdminSecret = "litmus-admin"
	// ChaosCenter's frontend proxies /auth and /api. The check reaches it
	// through the Gateway's litmus listener (apps/infra/gateway), at the
	// LoadBalancer IP cloud-provider-kind gives the proxy Istio deploys for it:
	// the API server's service proxy drops the token ChaosCenter needs.
	gatewayNamespace = "gateway"
	gatewayService   = "local-istio"
	chaosCenterPort  = 9091
)

// chaosCenterURL is ChaosCenter's address on the Gateway.
func chaosCenterURL(ctx context.Context, kube kubernetes.Interface) (string, error) {
	service, err := kube.CoreV1().Services(gatewayNamespace).Get(ctx, gatewayService, metav1.GetOptions{})
	if err != nil {
		return "", fmt.Errorf("the Gateway's Service: %w", err)
	}
	ingress := service.Status.LoadBalancer.Ingress
	if len(ingress) == 0 || ingress[0].IP == "" {
		return "", fmt.Errorf("%s has no LoadBalancer IP (is cloud-provider-kind running?)", gatewayService)
	}
	return fmt.Sprintf("http://%s:%d", ingress[0].IP, chaosCenterPort), nil
}

// post sends a JSON body and returns the response body; a non-2xx status is an error.
func post(ctx context.Context, url, token string, payload []byte) ([]byte, error) {
	request, err := http.NewRequestWithContext(ctx, http.MethodPost, url, bytes.NewReader(payload))
	if err != nil {
		return nil, err
	}
	request.Header.Set("Content-Type", "application/json")
	if token != "" {
		request.Header.Set("Authorization", "Bearer "+token)
	}
	response, err := http.DefaultClient.Do(request)
	if err != nil {
		return nil, err
	}
	defer response.Body.Close()
	body, err := io.ReadAll(response.Body)
	if err != nil {
		return nil, err
	}
	if response.StatusCode/100 != 2 {
		return nil, fmt.Errorf("%s: %s: %s", url, response.Status, body)
	}
	return body, nil
}

// readChaosState asks ChaosCenter, as admin, about this cluster's Chaos
// Infrastructure and ChaosHub. A failure to read is part of the state, so the
// Baseline keeps polling while ChaosCenter comes up.
func readChaosState(ctx context.Context, kube kubernetes.Interface) ChaosState {
	repoExperiments, err := countRepoExperiments()
	if err != nil {
		return ChaosState{Error: err.Error()}
	}
	state, err := askChaosCenter(ctx, kube)
	if err != nil {
		return ChaosState{Error: err.Error()}
	}
	state.RepoExperiments = repoExperiments
	return state
}

// countRepoExperiments counts what ChaosCenter lists as a hub's Experiments:
// experiments/<name>/<name>.chartserviceversion.yaml (docs/chaoshub.md).
func countRepoExperiments() (int, error) {
	matches, err := filepath.Glob("../experiments/*/*.chartserviceversion.yaml")
	if err != nil {
		return 0, err
	}
	count := 0
	for _, path := range matches {
		name := filepath.Base(filepath.Dir(path))
		if filepath.Base(path) == name+".chartserviceversion.yaml" {
			count++
		}
	}
	if count == 0 {
		return 0, fmt.Errorf("no Experiments under ../experiments (run from test/)")
	}
	return count, nil
}

type loginResponse struct {
	AccessToken string `json:"accessToken"`
	ProjectID   string `json:"projectID"`
}

func askChaosCenter(ctx context.Context, kube kubernetes.Interface) (ChaosState, error) {
	secret, err := kube.CoreV1().Secrets(litmusNamespace).Get(ctx, litmusAdminSecret, metav1.GetOptions{})
	if err != nil {
		return ChaosState{}, fmt.Errorf("the admin password Secret: %w", err)
	}
	base, err := chaosCenterURL(ctx, kube)
	if err != nil {
		return ChaosState{}, err
	}
	credentials, _ := json.Marshal(map[string]string{
		"username": string(secret.Data["username"]), "password": string(secret.Data["password"]),
	})
	body, err := post(ctx, base+"/auth/login", "", credentials)
	if err != nil {
		return ChaosState{}, fmt.Errorf("logging in: %w", err)
	}
	var login loginResponse
	if err := json.Unmarshal(body, &login); err != nil {
		return ChaosState{}, fmt.Errorf("parsing the login response: %w", err)
	}
	var data struct {
		ListInfras struct {
			Infras []struct {
				Name     string `json:"name"`
				IsActive bool   `json:"isActive"`
			} `json:"infras"`
		} `json:"listInfras"`
		ListChaosHub []struct {
			Name             string `json:"name"`
			TotalExperiments string `json:"totalExperiments"`
		} `json:"listChaosHub"`
	}
	err = graphQL(ctx, base, login,
		`query($p: ID!) { listInfras(projectID: $p) { infras { name isActive } }
		  listChaosHub(projectID: $p) { name totalExperiments } }`, &data)
	if err != nil {
		return ChaosState{}, err
	}
	var state ChaosState
	for _, infra := range data.ListInfras.Infras {
		if infra.Name == infraName && infra.IsActive {
			state.InfraConnected = true
		}
	}
	for _, hub := range data.ListChaosHub {
		if hub.Name == hubName {
			state.HubFound = true
			state.HubExperiments, _ = strconv.Atoi(hub.TotalExperiments)
		}
	}
	return state, nil
}

func graphQL(ctx context.Context, base string, login loginResponse, query string, into any) error {
	request, _ := json.Marshal(map[string]any{"query": query, "variables": map[string]string{"p": login.ProjectID}})
	body, err := post(ctx, base+"/api/query", login.AccessToken, request)
	if err != nil {
		return fmt.Errorf("querying ChaosCenter: %w", err)
	}
	var response struct {
		Data   json.RawMessage `json:"data"`
		Errors []struct {
			Message string `json:"message"`
		} `json:"errors"`
	}
	if err := json.Unmarshal(body, &response); err != nil {
		return fmt.Errorf("parsing the ChaosCenter response: %w", err)
	}
	if len(response.Errors) > 0 {
		return fmt.Errorf("ChaosCenter: %s", response.Errors[0].Message)
	}
	return json.Unmarshal(response.Data, into)
}
