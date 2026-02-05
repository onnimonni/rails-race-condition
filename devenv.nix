{ pkgs, ... }:

{
  packages = [
    pkgs.libyaml
    pkgs.pkg-config
  ];

  languages.ruby = {
    enable = true;
    package = pkgs.ruby_3_3;
    bundler.enable = true;
  };

  services.postgres = {
    enable = true;
    package = pkgs.postgresql_16;
    initialDatabases = [
      { name = "rails_race_condition_development"; }
      { name = "rails_race_condition_test"; }
    ];
    listen_addresses = "127.0.0.1";
  };

  services.redis = {
    enable = true;
  };

  env = {
    PKG_CONFIG_PATH = "${pkgs.libyaml}/lib/pkgconfig";
  };
}
