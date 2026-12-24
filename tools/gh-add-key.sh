#!/bin/sh

name=ka0s
full_path=$(realpath $0)
dir_path=$(dirname $full_path)
key_dir="$(dirname $dir_path)/keys"

gh repo deploy-key add "${key_dir}/id_rsa-${name}.pub" -t ${name} -w
