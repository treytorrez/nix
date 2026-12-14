{ pkgs, config, ... }:
{
  users.users.treyt = {
    isNormalUser = true;
    description = "Trey Torrez";
    # Login/sudo password from sops (neededForUsers decrypts it before
    # users are created). mutableUsers stays true: root console can still
    # reset the password if decryption ever fails on a new host.
    hashedPasswordFile = config.sops.secrets."user-password-hash".path;
    extraGroups = [
      "networkmanager"
      "wheel"
      "input"
    ];
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINB1GwGfYzQtX43Arq+Uh8Wgw7bfRMbxDLuawUGMWCG0 treyt@laptop"
    ];
    shell = pkgs.zsh;
  };
  security.sudo.extraRules = [{
    users = [ "treyt" ];
    commands = [{
     command = "${pkgs.nixos-rebuild}/bin/nixos-rebuild";
      options = [ "NOPASSWD" ];
    }];
  }];
}
