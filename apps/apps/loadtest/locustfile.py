# Browses sock-shop like a shopper. Runs as the Core Locust (locust.yaml), which
# kustomize mounts it into (configMapGenerator); try it locally with
#   locust -f locustfile.py --host http://<Gateway IP>:8079   (make cluster-urls)

import base64

from locust import HttpUser, TaskSet, task, between
from random import randint, choice


def catalogue_of(response):
    """The catalogue, or None while the target is missing or failing."""
    # status_code, not ok: on a refused connection Locust's ok re-raises;
    # under chaos a 200 can still carry a body that is not JSON
    if response.status_code != 200:
        return None
    try:
        return response.json()
    except ValueError:
        return None


class WebTasks(TaskSet):

    @task
    def load(self):
        base64string = base64.b64encode(bytes('user:password', 'utf-8')).decode("ascii")
        response = self.client.get("/catalogue")
        catalogue = catalogue_of(response)
        if not isinstance(catalogue, list) or not catalogue:
            # no target between Experiment runs, or it is failing: the failed
            # request is counted, the iteration ends without a traceback
            return
        category_item = choice(catalogue)
        item_id = category_item["id"]

        self.client.get("/")
        self.client.get("/login", headers={"Authorization":"Basic %s" % base64string})
        self.client.get("/category.html")
        self.client.get("/detail.html?id={}".format(item_id), name="/detail.html?id=[id]")
        self.client.delete("/cart")
        self.client.post("/cart", json={"id": item_id, "quantity": 1})
        self.client.get("/basket.html")
        # checkout is off; it was noted as giving roughly 10% errors (unverified)
        # self.client.post("/orders")


class Web(HttpUser):
    tasks = {WebTasks: 2}
    # Steady, light traffic: enough for the probes, Kiali and traces to measure,
    # little enough for one kind node that also runs the Faults.
    wait_time = between(1, 3)
