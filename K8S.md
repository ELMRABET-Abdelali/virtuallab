# Atelier Kubernetes

Ubuntu 24.04 dédié, VPC privé, consulter les règles de pare-feu sur la plateforme. Tests multi-VM nécessaires.

## 1. Préparer les 3 VM
MASTER + WORKER1 + WORKER2

Le master héberge le control plane, les deux autres exécutent les workloads. Réutiliser les workers du TP Swarm.

### Vérifier chaque VM
```bash
hostname
ip -br addr
free -h
lsblk
ip route
```

### Cloner le dépôt sur chaque VM en mode manuel
```bash
apt update
apt install -y git curl ca-certificates
if [ -d /root/virtuallab/.git ]; then
  git -C /root/virtuallab pull --ff-only
else
  git clone https://github.com/ELMRABET-Abdelali/virtuallab.git /root/virtuallab
fi
cd /root/virtuallab/cluster
```

Résultat attendu : 3 IP privées distinctes ; Ubuntu 24.04. Exemple 192.168.50.0/24. Ne pas chevaucher les réseaux Pods 10.244.0.0/16, Services 10.96.0.0/12 ni Docker.

## 2. Quitter Swarm et désactiver Docker
WORKER1 puis WORKER2

Le script automatique contrôle l'identité du Swarm et refuse les autres stacks ou conteneurs actifs. Les données restent en place ; pas de migration automatique.

### Sur worker1 : vérifier et retirer seulement la stack du TP
```bash
docker stack ls
docker service ls
docker stack rm vlwp
docker service ls
# Attendre la disparition des services.
```

### Worker2 : quitter
```bash
docker swarm leave
docker ps
```

### Worker1 : quitter après worker2
```bash
docker swarm leave --force
docker stop vl-portainer
docker ps
# Uniquement si aucun autre conteneur actif :
systemctl disable --now docker.socket docker.service
systemctl stop nginx
systemctl disable nginx
mv /etc/exports.d/vl-swarm-wp.exports /etc/exports.d/vl-swarm-wp.exports.disabled
exportfs -ra
```

### Worker2 : désactiver Docker si aucun conteneur actif
```bash
docker ps
systemctl disable --now docker.socket docker.service
```

Résultat attendu : Swarm inactif, données conservées, Docker Engine arrêté. Ne pas utiliser docker system prune. Containerd reste disponible.

## 3. Installer containerd et kubeadm
LES TROIS MACHINES · root

Kubelet utilise le runtime containerd via CRI. Version de cours Kubernetes 1.35, cgroup systemd, swap désactivée, forwarding et modules réseau.

### Préparer le noyau (extrait explicatif)
```bash
swapoff -a
modprobe overlay
modprobe br_netfilter
sysctl -w net.ipv4.ip_forward=1
sysctl -w net.bridge.bridge-nf-call-iptables=1
```

### Installer la configuration persistante
```bash
cd /root/virtuallab/cluster
bash kube-install.sh IP_PRIVEE_DE_CETTE_MACHINE
kubeadm version
containerd --version
crictl --runtime-endpoint unix:///run/containerd/containerd.sock info
```

Résultat attendu : containerd actif et CRI fonctionnel ; kubeadm 1.35.x. Kubelet peut redémarrer avant init/join.

## 4. Initialiser le master + Flannel
MASTER · root

kubeadm crée API, etcd, scheduler, controller-manager. Flannel VXLAN connecte les Pods sur le réseau privé.

### Initialiser une seule fois
```bash
hostnamectl set-hostname vl-master
cd /root/virtuallab/cluster
bash kube-master.sh MASTER_PRIVATE_IP
```

### Observer les composants et générer la commande join
```bash
kubectl get nodes -o wide
kubectl get pods -A
kubectl -n kube-flannel get daemonset
kubeadm token create --ttl 30m --print-join-command
```

Résultat attendu : vl-master présent, composants control plane actifs ; commande join confidentielle, valide 30 min.

## 5. Joindre les deux workers
WORKER1, WORKER2 puis MASTER

Chaque worker rejoint l'API privée avec le jeton et le hash CA. Noms fixes pour identifier les nœuds et le PV local.

### Worker1
```bash
hostnamectl set-hostname vl-worker1
# Copier la commande kubeadm join du master et ajouter :
# --node-name vl-worker1 --cri-socket unix:///run/containerd/containerd.sock
```

### Worker2
```bash
hostnamectl set-hostname vl-worker2
# Copier la commande kubeadm join du master et ajouter :
# --node-name vl-worker2 --cri-socket unix:///run/containerd/containerd.sock
```

### Master : attendre Ready
```bash
kubectl wait --for=condition=Ready node/vl-master node/vl-worker1 node/vl-worker2 --timeout=240s
kubectl get nodes -o wide
kubectl get pods -A
```

Résultat attendu : 3 nœuds Ready ; Flannel et CoreDNS opérationnels. Master réservé au control plane.

## 6. Stockage NFS, CSI et PVC
MASTER + WORKER1

Le pilote CSI provisionne dynamiquement un PV pour le PVC WordPress RWX. MariaDB utilise un PV local RWO sur worker1.

### Worker1 : dossier de la base
```bash
install -d -m 755 /srv/vl-cluster/k8s-db
```

### Master : serveur NFS et pilote CSI
```bash
cd /root/virtuallab/cluster
bash nfs.sh /srv/vl-cluster/k8s-wp MASTER_PRIVATE_IP WORKER1_PRIVATE_IP WORKER2_PRIVATE_IP
curl -fsSL https://raw.githubusercontent.com/kubernetes-csi/csi-driver-nfs/v4.12.1/deploy/install-driver.sh -o /tmp/vl-nfs-csi.sh
bash /tmp/vl-nfs-csi.sh v4.12.1
kubectl -n kube-system rollout status deployment/csi-nfs-controller --timeout=180s
kubectl -n kube-system rollout status daemonset/csi-nfs-node --timeout=180s
kubectl get csidriver
```

Résultat attendu : nfs.csi.k8s.io disponible. no_root_squash limité aux 3 IP de confiance pour les changements de propriétaire ; jamais Internet. La taille demandée d'un PVC NFS n'est pas un quota.

## 7. Déployer WordPress avec YAML
MASTER · root

Namespace, StorageClass, PVC, PV local, ServiceAccount, Role, RoleBinding, Deployment, Service. Secrets DB générés hors Git ; WordPress 1 puis 2 réplicas.

### Lire le YAML et déployer
```bash
cd /root/virtuallab/cluster
cat k8s-wordpress.yml
bash kube-deploy.sh MASTER_PRIVATE_IP WORKER1_PRIVATE_IP WORKER2_PRIVATE_IP
```

### Vérifier
```bash
kubectl -n vl-wordpress get deploy,pods,svc,pvc -o wide
kubectl get pv
kubectl get storageclass
kubectl -n vl-wordpress get events --sort-by=.lastTimestamp
```

Résultat attendu : 2 Pods WordPress sur workers différents ; DB unique ; PVC wordpress Bound avec PV NFS dynamique ; PVC db Bound avec PV local. Le script prouve le RWX en écrivant dans un Pod puis en lisant dans l'autre.

## 8. RBAC et services
MASTER · root

RBAC limite l'accès à l'API. Le compte observer peut lister les Pods mais pas les Secrets. WordPress n'a pas besoin de jeton API.

### Tester les autorisations
```bash
kubectl auth can-i list pods --as=system:serviceaccount:vl-wordpress:observer -n vl-wordpress
kubectl auth can-i get secrets --as=system:serviceaccount:vl-wordpress:observer -n vl-wordpress
kubectl -n vl-wordpress get role,rolebinding,serviceaccount
```

### Observer le réseau et les endpoints
```bash
kubectl -n vl-wordpress get svc wordpress
kubectl -n vl-wordpress get endpointslices -l kubernetes.io/service-name=wordpress
kubectl -n vl-wordpress get pods -o wide
```

Résultat attendu : yes puis no ; NodePort 30080 privé ; MariaDB ClusterIP uniquement.

## 9. Load balancing et persistance
MASTER + navigateur

Nginx sur le master transfère vers les deux NodePorts privés, puis le Service distribue vers les Pods Ready. C'est un proxy de laboratoire, pas un NodeBalancer managé.

### Tester les trois points
```bash
curl -fsSL --max-time 15 http://WORKER1_PRIVATE_IP:30080/wp-login.php -o /dev/null
curl -fsSL --max-time 15 http://WORKER2_PRIVATE_IP:30080/wp-login.php -o /dev/null
curl -fsSL --max-time 15 http://127.0.0.1/wp-login.php -o /dev/null
```

### Recréer un Pod
```bash
POD=$(kubectl -n vl-wordpress get pods -l app=wordpress -o jsonpath='{.items[0].metadata.name}')
kubectl -n vl-wordpress delete pod "$POD"
kubectl -n vl-wordpress rollout status deployment/wordpress --timeout=180s
kubectl -n vl-wordpress get pods,pvc -o wide
```

Résultat attendu : Site via http://MASTER_PUBLIC_IP/. Le Pod est remplacé, PVC toujours Bound. Fermer l'ancien port 80 du worker1. Base, NFS et control plane ne sont pas HA.
