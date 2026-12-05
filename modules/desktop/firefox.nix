# Firefox: policies for the settings Firefox Sync does not cover.
#
# Firefox Sync owns bookmarks, passwords, addresses/cards, add-ons, tabs and
# synced preferences, so this file deliberately leaves Firefox Accounts and the
# password manager alone.
{...}: {
  programs.firefox.policies = {
    DisableTelemetry = true;
    DisableFirefoxStudies = true;
    DisablePocket = true;
    DontCheckDefaultBrowser = true;
    OverrideFirstRunPage = "";
    OverridePostUpdatePage = "";

    FirefoxHome = {
      Search = true;
      TopSites = true;
      SponsoredTopSites = false;
      Highlights = true;
      Pocket = false;
      SponsoredPocket = false;
      Snippets = false;
    };

    SearchEngines = {
      Default = "DuckDuckGo";
      Add = [
        {
          Name = "Nix Packages";
          URLTemplate = "https://search.nixos.org/packages?type=packages&query={searchTerms}";
          Alias = "@np";
        }
        {
          Name = "NixOS Wiki";
          URLTemplate = "https://wiki.nixos.org/w/index.php?search={searchTerms}";
          Alias = "@nw";
        }
      ];
      Remove = ["Bing"];
    };

    Preferences = {
      "browser.tabs.firefox-view" = false;
      "browser.urlbar.suggest.searches" = false;
      "browser.search.suggest.enabled" = false;
      "browser.download.useDownloadDir" = false;
      "browser.newtabpage.activity-stream.showSponsored" = false;
      "browser.newtabpage.activity-stream.showSponsoredTopSites" = false;
      "browser.urlbar.suggest.quicksuggest.sponsored" = false;
    };

    # Noctalia themes Firefox through the Pywalfox extension; this only makes
    # sure the add-on is present. Noctalia installs its native host itself.
    ExtensionSettings = {
      "pywalfox@frewacom.org" = {
        installation_mode = "normal_installed";
        install_url = "https://addons.mozilla.org/firefox/downloads/latest/pywalfox/latest.xpi";
      };
    };
  };
}
