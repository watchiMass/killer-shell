# Cluster Kubernetes de test

Ce lab crée trois VMs Ubuntu 24.04 avec Vagrant et libvirt :

- `controlplane` (`172.30.1.2`), nœud de contrôle kubeadm et point d'entrée de travail ;
- `node01` (`172.30.1.3`) et `node02` (`172.30.1.4`), nœuds workers réinscriptibles pour les exercices.

Le cluster utilise Kubernetes 1.31, containerd, Calico (NetworkPolicy), Helm et
les outils `etcd`/`etcdctl`. Le controlplane n'est pas tainté afin que les
exercices de placement sur les trois nœuds puissent être réalisés.
Bash est configuré comme shell de connexion pour les comptes `vagrant` et
`root` du controlplane et des deux nœuds workers.

## Prérequis

Installer Vagrant, le plugin `vagrant-libvirt`, libvirt/KVM, `rsync` et
`ssh-keygen` sur l'hôte. Le box `cloud-image/ubuntu-24.04` est téléchargé par
Vagrant s'il n'est pas déjà présent. Les VMs ont besoin d'un accès Internet
pour installer Kubernetes et télécharger les images et charts utilisés par
les exercices.

## Démarrer

Depuis la racine du dépôt :

```bash
./cluster/up.sh
vagrant ssh controlplane
```

le script crée une clé SSH dédiée dans `.vagrant/` (exclu de Git), puis lance
les trois VMs. Depuis le controlplane, les scripts d'exercice sont disponibles
dans `/workspace` :

Si les VMs existaient déjà avant la configuration de Bash, `vagrant up` ne
relance pas leur provisionnement. Pour mettre à jour le shell de connexion de
l'utilisateur `vagrant`, exécuter une fois depuis l'hôte :

```bash
vagrant ssh controlplane -c 'sudo usermod --shell /bin/bash vagrant'
vagrant ssh node01 -c 'sudo usermod --shell /bin/bash vagrant'
vagrant ssh node02 -c 'sudo usermod --shell /bin/bash vagrant'
```

Fermer ensuite la session SSH existante (`exit`) et se reconnecter pour que le
nouveau shell soit pris en compte.

```bash
cd /workspace
bash serie01/03-scale-statefulset/setup.bash
bash serie01/03-scale-statefulset/validate.sh
```

Lancer `setup.bash` puis `validate.sh` pour un seul exercice à la fois, et
utiliser son `cleanup.sh` si nécessaire. Les commandes `ssh node01` des
exercices fonctionnent depuis le compte `vagrant` du controlplane. Les
résultats sous `/opt/course` et les modifications du cluster restent dans les
VMs.

Pour actualiser les fichiers synchronisés après modification du dépôt :

```bash
vagrant rsync
```

## Arrêter et réinitialiser

```bash
vagrant halt
vagrant destroy -f
```

`vagrant destroy -f` supprime les trois VMs et leurs données. Le prochain
`./cluster/up.sh` reconstruit un cluster neuf.
