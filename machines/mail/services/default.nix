{ ... }:

{
  imports = [
    ./acme.nix
    ./caddy.nix
    ./postgresql.nix
    ./roundcube.nix
    ./stalwart-list-mgr.nix
    ./stalwart.nix
  ];
}
