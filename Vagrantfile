Vagrant.configure("2") do |config|
  config.vm.box = "cloud-image/ubuntu-24.04"
  config.vm.box_check_update = false
  config.vm.synced_folder ".", "/workspace",
    type: "rsync",
    rsync__exclude: [".git/", ".vagrant/"]

  lab_key = File.join(__dir__, ".vagrant", "killer-shell", "id_ed25519")
  lab_public_key = "#{lab_key}.pub"

  config.vm.define "controlplane" do |controlplane|
    controlplane.vm.hostname = "controlplane"
    controlplane.vm.network "private_network", ip: "172.30.1.2"
    controlplane.vm.provision "shell", path: "cluster/provision/common.sh",
      args: ["controlplane", "172.30.1.2"]
    if File.file?(lab_key) && File.file?(lab_public_key)
      controlplane.vm.provision "file", source: lab_key,
        destination: "/tmp/killer-shell-lab-key"
      controlplane.vm.provision "file", source: lab_public_key,
        destination: "/tmp/killer-shell-lab-key.pub"
    end
    controlplane.vm.provision "shell", path: "cluster/provision/controlplane.sh"

    controlplane.vm.provider :libvirt do |libvirt|
      libvirt.cpus = 2
      libvirt.memory = 3072
    end
  end

  config.vm.define "node01" do |node|
    node.vm.hostname = "node01"
    node.vm.network "private_network", ip: "172.30.1.3"
    node.vm.provision "shell", path: "cluster/provision/common.sh",
      args: ["node01", "172.30.1.3"]
    if File.file?(lab_key) && File.file?(lab_public_key)
      node.vm.provision "file", source: lab_key,
        destination: "/tmp/killer-shell-lab-key"
      node.vm.provision "file", source: lab_public_key,
        destination: "/tmp/killer-shell-lab-key.pub"
    end
    node.vm.provision "shell", path: "cluster/provision/worker.sh"

    node.vm.provider :libvirt do |libvirt|
      libvirt.cpus = 2
      libvirt.memory = 2046
    end
  end

  config.vm.define "node02" do |node|
    node.vm.hostname = "node02"
    node.vm.network "private_network", ip: "172.30.1.4"
    node.vm.provision "shell", path: "cluster/provision/common.sh",
      args: ["node02", "172.30.1.4"]
    if File.file?(lab_key) && File.file?(lab_public_key)
      node.vm.provision "file", source: lab_key,
        destination: "/tmp/killer-shell-lab-key"
      node.vm.provision "file", source: lab_public_key,
        destination: "/tmp/killer-shell-lab-key.pub"
    end
    node.vm.provision "shell", path: "cluster/provision/worker.sh"

    node.vm.provider :libvirt do |libvirt|
      libvirt.cpus = 2
      libvirt.memory = 2046
    end
  end
end
