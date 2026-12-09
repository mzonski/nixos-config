{
  delib,
  host,
  lib,
  allHosts,
  ...
}:
let
  inherit (delib)
    module
    boolOption
    intOption
    strOption
    moduleOptions
    ;
  serviceName = "prometheus";
in
module {
  name = "services.${serviceName}";

  options = moduleOptions {
    enable = boolOption false;
    uiPort = intOption 8087;
    domainUrl = strOption "";
    dataDir = strOption "/nas/databases/${serviceName}";
  };

  myconfig.ifEnabled =
    { myconfig, cfg, ... }:
    {
      services.${serviceName}.domainUrl = "https://${serviceName}.${myconfig.homelab.rootDomain}";

      homelab.reverse-proxy.${serviceName} = {
        port = cfg.uiPort;
        root = true;
        requireAuth = false;
      };
    };

  nixos.ifEnabled =
    { myconfig, cfg, ... }:
    let
      # Every exporter registered in `myconfig.homelab.monitoring.exporters` on any host, grouped by job.
      registered = lib.concatLists (
        lib.mapAttrsToList (
          hostName: _:
          lib.mapAttrsToList (name: exporter: {
            inherit exporter;
            address = if exporter.address != null then exporter.address else hostName;
            job = if exporter.job != null then exporter.job else name;
          }) allHosts.${hostName}.config.myconfig.homelab.monitoring.exporters
        ) myconfig.hosts
      );

      exporterScrapeConfigs = lib.mapAttrsToList (
        job: entries:
        let
          first = (lib.head entries).exporter;
        in
        {
          job_name = job;
          static_configs = map (
            { address, exporter, ... }:
            {
              targets = [ "${address}:${toString exporter.port}" ];
            }
            // lib.optionalAttrs (exporter.labels != { }) { inherit (exporter) labels; }
          ) entries;
        }
        // lib.optionalAttrs (first.interval != null) { scrape_interval = first.interval; }
        // lib.optionalAttrs (first.timeout != null) { scrape_timeout = first.timeout; }
      ) (lib.groupBy (e: e.job) registered);
    in
    {
      systemd.services.prometheus = {
        after = [ "zfs.target" ];
        requires = [ "zfs.target" ];
      };

      services.${serviceName} = {
        enable = true;
        webExternalUrl = cfg.domainUrl;
        # stateDir = cfg.dataDir;
        listenAddress = "127.0.0.1";
        port = cfg.uiPort;
        globalConfig.scrape_interval = "10s";
        retentionTime = "90d";

        scrapeConfigs = exporterScrapeConfigs;
      };
    };
}
