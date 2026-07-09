clear
MP=$1
USER="$(whoami)"

sudo mkdir -p "$MP/uploads"
sudo chown -R "$USER":"$USER" "$MP/uploads"
sudo chmod -R u+rwX "$MP/uploads"
lua5.4 server.lua $2
