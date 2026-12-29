{ config, lib, ... }:
{
  # Internet-only VPN for devices that cannot run Tailscale.
  networking.wireguard.interfaces.wg0 = {
    ips = [ "10.90.0.1/24" ];
    # HAProxy only binds 443/tcp; hotel networks rarely block 443/udp.
    listenPort = 443;
    mtu = 1420;
    privateKeyFile = config.sops.secrets.wireguard_private_key.path;

    peers = [
      {
        name = "travel-router";
        publicKey = "qqr0mVrf3EW05nG5EGss7hdRQOMppdJ55nntn+TW0AA=";
        allowedIPs = [ "10.90.0.2/32" ];
      }
      {
        name = "iphone";
        publicKey = "1teVAAjZDWUb7NESbPgyvIfkgRufiVzBfhQr2xINoyE=";
        allowedIPs = [ "10.90.0.3/32" ];
      }
      {
        name = "macbook-air";
        publicKey = "n7ha1CkuvteHJr88YUj4V+hViFv1A0pPP4eWp6vJ7F8=";
        allowedIPs = [ "10.90.0.4/32" ];
      }
    ];
  };

  networking.nat = {
    enable = true;
    externalInterface = "eth0";
    internalInterfaces = [ "wg0" ];
  };

  networking.firewall = {
    allowedUDPPorts = [ 443 ];

    # mkBefore: the nat module adds its own wg0 -> eth0 accept, and the drop has to win.
    extraForwardRules = lib.mkBefore ''
      iifname "wg0" ip daddr { 10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16, 169.254.0.0/16, 100.64.0.0/10 } drop
      iifname "wg0" tcp flags syn tcp option maxseg size set 1380
    '';
  };
}
