# ============================================================================
# podman: container runtime.
# ============================================================================
{ ... }:
{
  virtualisation.podman = {
    enable = true;
    # dockerCompat = true;         # 'docker' command aliases to podman
    # dockerSocket.enable = true;   # expose a Docker-compatible socket
  };
}