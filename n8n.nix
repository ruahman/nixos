{ ... }:

{
  # n8n: workflow automation, web UI at http://localhost:5678.
  # Runs as a DynamicUser systemd service; data (SQLite DB, encryption key) in /var/lib/n8n.
  # The owner account is created in the browser on first visit.
  services.n8n = {
    enable = true;
    openFirewall = false; # local only; GENERIC_TIMEZONE defaults to time.timeZone
    environment = {
      N8N_LISTEN_ADDRESS = "127.0.0.1";
    };
  };
}
