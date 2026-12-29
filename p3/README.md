# Part 3 – K3d and Argo CD

Use an amd64 Debian or Ubuntu VM with systemd, Docker support and internet
access. Run the commands below from `p3/` without Vagrant.

K3d runs K3s inside Docker. Argo CD watches the public GitHub repository
and deploys its manifests into `dev`. The application is available at
`http://localhost:8888/` inside the VM.

## 1. Install the tools

```bash
sudo ./scripts/install.sh
```

This installs Docker, Git, curl, K3d and kubectl. The deployment script
uses sudo for K3d if your account cannot access Docker directly.

## 2. Publish the app once

Create an [empty public GitHub repository](https://github.com/new) named
`ael-khel-iot`. Its name must include a team member's 42 login. If using
another account or name, change `repoURL` in [application.yaml](confs/application.yaml)
and the push URL below.

With Git and GitHub SSH access configured, publish just the two app files
at the root of the new repository. Keep this checkout outside the project.

```bash
git init -b main ~/ael-khel-iot
cp confs/app/*.yaml ~/ael-khel-iot/
git -C ~/ael-khel-iot add deployment.yaml service.yaml
git -C ~/ael-khel-iot commit -m "Deploy playground v1"
git -C ~/ael-khel-iot remote add origin git@github.com:AMehdiKh/ael-khel-iot.git
git -C ~/ael-khel-iot push -u origin main
```

You can also upload both files through GitHub's web interface on `main`.
Once published, the GitHub copy controls the live version.

## 3. Deploy and check

```bash
./scripts/deploy.sh
export KUBECONFIG="$HOME/.kube/k3d-iot.yaml"
kubectl get nodes
kubectl get ns argocd dev
kubectl get applications -n argocd
kubectl get deployment,pods,svc -n dev
curl http://localhost:8888/
```

Repeat the `export` in each new terminal. The cluster uses its own kubeconfig
and localhost ports 6550 (API) and 8888 (app). K3d maps port 8888 to the
Service's NodePort 30888, which sends traffic to Pod port 8888.

Expect `Synced`, `Healthy`, one ready Pod and a JSON response with `"message":"v1"`.
If the initial downloads take too long, check `kubectl get pods -A` and
`kubectl get events -A --sort-by=.metadata.creationTimestamp`. You can run
`./scripts/deploy.sh` again on the running cluster.

## 4. Open the Argo CD dashboard

```bash
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d
echo
kubectl -n argocd port-forward svc/argocd-server 8080:443
```

Keep this terminal open. Visit <https://localhost:8080> in the VM, use the
local self-signed certificate and sign in as `admin` with the printed password.
Open `wil-playground` to watch the next sync.

## 5. Demonstrate the automatic update

In the public repository, change `wil42/playground:v1` to `wil42/playground:v2`
in `deployment.yaml`. Commit on GitHub or use the checkout from step 2.

```bash
sed -i 's|wil42/playground:v1|wil42/playground:v2|' ~/ael-khel-iot/deployment.yaml
git -C ~/ael-khel-iot commit -am "Deploy playground v2"
git -C ~/ael-khel-iot push
```

Argo CD polls Git automatically. Allow a few minutes for the new commit
and image download. In the VM, watch the version change without rerunning
the deployment script or applying the app YAML manually.

```bash
watch -n 3 'kubectl get applications -n argocd; kubectl get deployment -n dev -o wide; curl -sS http://localhost:8888/'
```

Press Ctrl+C once the response shows `v2`. Change the tag back to `v1` and
push again to reset the demo.

## Remove the lab

To delete only this cluster, run `k3d cluster delete iot` (use `sudo` if
required for Docker), then `unset KUBECONFIG`.
