{
  config,
  ...
}:

{
  age.secrets.tuwunel-reg-token = {
    file = ../secrets/tuwunel-reg-token.age;
    owner = config.services.matrix-tuwunel.user;
  };
  services.matrix-tuwunel = {
    enable = true;
    settings = {
      global.allow_federation = false;
      global.allow_registration = true;
      global.registration_token_file = config.age.secrets.tuwunel-reg-token.path;
      global.server_name = "joukamachi.net";
    };
  };

  services.caddy = {
    virtualHosts."chat.joukamachi.net".extraConfig = ''
      reverse_proxy http://localhost:${toString config.services.matrix-tuwunel.settings.global.port}
      request_body {
        max_size ${toString config.services.matrix-tuwunel.settings.global.max_request_size}
      }
    '';
  };
}
