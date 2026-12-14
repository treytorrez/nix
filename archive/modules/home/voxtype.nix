{
  pkgs,
  voxtype,
  hostname ? "laptop",
  ...
}:
{
  programs.voxtype = {
    enable = true;
    # Use the flake's wrapped Whisper build: Vulkan on the laptop, CPU
    # elsewhere (the 2013 iMac `desktop`'s GPU may lack Vulkan).
    package = voxtype.packages.${pkgs.stdenv.hostPlatform.system}.${
      if hostname == "laptop" then "vulkan" else "default"
    };
    engine = "whisper";
    model.name = "base.en";

    service.enable = true;

    settings = {
      whisper = {
        language = "en";
        # Unload the model after transcription for minimal idle footprint.
        on_demand_loading = true;
        # Let the hybrid laptop dGPU sleep between transcriptions.
        gpu_isolation = (hostname == "laptop");
      };
      text.spoken_punctuation = true;
      audio.feedback = {
        enabled = true;
        theme = "mechanical";
        volume = 0.4;
      };
      output.notification = {
        on_recording_start = true;
        on_recording_stop = true;
        on_transcription = true;
      };
      # Hyprland owns the toggle (SUPER+V); disable VoxType's own hotkey/tray.
      tray.enabled = false;
      hotkey.enabled = false;
    };
  };
}