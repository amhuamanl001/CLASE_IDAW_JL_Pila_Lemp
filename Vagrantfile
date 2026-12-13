Vagrant.configure("2") do |config|
  config.vm.box = "debian/bookworm64"
  config.vm.hostname = "lempAlexander"
  config.vm.network "forwarded_port", guest: 80, host: 8080,
    host_ip: "127.0.0.1"
  config.vm.network "forwarded_port", guest: 443, host: 8443,
    host_ip: "127.0.0.1"

  config.vm.provider "virtualbox" do |vb|
    vb.name = "lempAlexander"
    vb.memory = 2048
  end

  config.vm.provision "shell", path: "provision/lemp.sh"
  config.vm.provision "shell", path: "provision/wordpress.sh"
  config.vm.provision "shell", path: "provision/https.sh"
end
