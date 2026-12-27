{
  pkgs,
  inputs,
  lib,
  ...
}:
let
  # Chrome web-app app_ids. Find them with:
  #   mmsg get all-clients | from json | get clients | select appid title
  googleCalendar = "chrome-kjbdgfilnfhdoflbpgamdcdgpehopbep-Default";
  telegram = "chrome-ibblmnobmgdmpoeblocemifbpglakpoi-Default";
  whatsapp = "chrome-hnpfjngllnobngcgfapefoaidbinmjnm-Default";
in
{

  wayland.windowManager.mango = {
    enable = true;

    settings = {
      xkb_rules_layout = "us";
      xkb_rules_variant = "altgr-intl";
      xkb_rules_options = "ctrl:nocaps";
      trackpad_send_events_mode = "2";
      bind = [
        # Launchers
        "SUPER,Return,spawn,foot"
        "SUPER,space,spawn,rofi -show drun"

        # Window management
        "SUPER,q,killclient"
        "SUPER,m,quit"
        "SUPER,f,togglefullscreen"

        # Set specific layout
        "SUPER,t,setlayout,tile"
        "SUPER,g,setlayout,grid"
        "SUPER,s,setlayout,scroller"

        # screen shot
        "NONE,Print,spawn,sh -c 'grim \"$HOME/Pictures/Screenshots/$(date +%Y%m%d%H%M%S).png\"'"

        # color picker: click a pixel, hex is copied to clipboard
        "SUPER+SHIFT,c,spawn,hyprpicker -a"

        # lock screen
        "SUPER+SHIFT,l,spawn,swaylock"

        # Voxtype: Super+V toggles dictation, Super+Shift+V cancels
        # (also pokes mangobar via SIGRTMIN+9 so the mic icon updates instantly)
        "SUPER,v,spawn_shell,voxtype record toggle; sleep 0.2; pkill -RTMIN+9 mangobar"
        "SUPER+SHIFT,v,spawn_shell,voxtype record cancel; sleep 0.2; pkill -RTMIN+9 mangobar"

        # Multi-monitor: focus / send window to the other monitor
        "SUPER,comma,focusmon,left"
        "SUPER,period,focusmon,right"
        "SUPER+SHIFT,comma,tagmon,left"
        "SUPER+SHIFT,period,tagmon,right"
        "SUPER,o,focusmon,next" # cycle through monitors with one key

        # Focus with arrow keys
        "SUPER,h,focusdir,left"
        "SUPER,l,focusdir,right"
        "SUPER,k,focusdir,up"
        "SUPER,j,focusdir,down"
        "SUPER,Left,viewtoleft,0"
        "SUPER,Right,viewtoright,0"
      ]
      ++ lib.concatMap (n: [
        "SUPER,${toString n},view,${toString n}"
        "SUPER+SHIFT,${toString n},tag,${toString n}"
      ]) (lib.range 1 9);

      #  to find the appid for apps
      #  mmsg get all-clients | from json | get clients | select appid title
      window_rule = [
        "tags:9,app_id:google-chrome"
        "tags:9,app_id:firefox"
        "tags:8,app_id:thunar"
        "tags:7,app_id:com.anthropic.Claude"
        "tags:7,app_id:openbot"
        "tags:6,app_id:${googleCalendar}"
        "tags:5,app_id:zoom"
        "tags:4,app_id:com.github.PintaProject.Pinta"
        "tags:3,app_id:emacs"
        "tags:3,app_id:thunderbird"
        "tags:2,app_id:discord"
        "tags:2,app_id:${telegram}"
        "tags:2,app_id:${whatsapp}"
        "tags:1,app_id:foot"
      ];

      exec_once = [
        "swaybg -i /etc/nixos/wallpapers/nixos.png -m fill"
        "swaync"
        "wl-clipboard"
        "grim"
        "gobatmon" # battery monitor
      ];

    };

  };

  services.mangobar = {
    enable = true;
    settings = {
      modules-left = [
        "workspaces"
        "layout"
        "window"
      ];
      modules-right = [
        "custom/voxtype-rec"
        "custom/voxtype"
        "custom/ssid"
        "custom/wifi"
        "cpu"
        "memory"
        "custom/disk"
        "battery"
        "clock#date"
        "clock#time"
      ];
      # Voxtype dictation state: idle / recording / transcribing / stopped.
      # Polls every second; Super+V also sends SIGRTMIN+9 for an instant refresh.
      # mangobar has no per-state CSS for custom modules and hides modules with
      # empty output, so recording gets its own red module (#custom-voxtype-rec)
      # and the normal one blanks itself while recording.
      "custom/voxtype-rec" = {
        exec = ''[ "$(voxtype status 2>/dev/null)" = recording ] && echo "󰍬 REC" || true'';
        interval = 1;
        signal = 9;
        format = "{}";
        on-click = "voxtype record toggle; sleep 0.2; pkill -RTMIN+9 mangobar";
      };
      "custom/voxtype" = {
        exec = ''case "$(voxtype status 2>/dev/null)" in recording) ;; transcribing) echo "󰔟 …" ;; idle) echo "󰍭" ;; *) echo "󰍭 off" ;; esac'';
        interval = 1;
        signal = 9;
        format = "{}";
        on-click = "voxtype record toggle; sleep 0.2; pkill -RTMIN+9 mangobar";
      };
      "custom/ssid" = {
        exec = ''nmcli -t -f ACTIVE,SSID dev wifi | awk -F: '$1=="yes"{print $2}' '';
        interval = 10;
        format = "󰖩 {}";
      };
      "custom/wifi" = {
        exec = ''nmcli -t -f IN-USE,SIGNAL dev wifi | awk -F: '$1=="*"{print $2"%"}' '';
        interval = 10;
        format = "{}";
      };
      "custom/disk" = {
        exec = ''df -h / | awk 'NR==2{print $3"/"$2}' '';
        interval = 60;
        format = "󰋊 {}";
      };
      "clock#date" = {
        format = " {:L%b%d·%A}";
      };
      "clock#time" = {
        format = " {:L%I:%M %p}";
      };
    };
  };

  # A user style.css replaces mangobar's built-in CSS entirely, so start from
  # the upstream default and append our overrides.
  xdg.configFile."mangobar/style.css".text = builtins.readFile "${inputs.mangobar}/style.css" + ''

    /* Voxtype: red pill while recording */
    #custom-voxtype-rec {
        background-color: #cc241d;
        color: #fbf1c7;
    }
  '';

  programs.swaylock = {
    enable = true;
    # Package choice: pkgs.swaylock or pkgs.swaylock-effects (for blur/fade)
    package = pkgs.swaylock;

    settings = {
      # Visual layout
      # color = "000000";             # Solid black background
      # image = "/path/to/wall.png"; # Or use a wallpaper image instead
      image = "/etc/nixos/wallpapers/nixos.png";
      scaling = "fill";

      # Indicator options
      indicator = true;
      indicator-radius = 100;
      indicator-thickness = 7;

      # Color themes for the ring (Hex codes without '#')
      ring-color = "ffffff";
      key-hl-color = "8839ef"; # Highlight color when typing
      line-color = "00000000"; # Invisible inner line
      inside-color = "00000088"; # Semi-transparent inside circle

      # Behavior
      show-failed-attempts = true;
      ignore-empty-password = true;
    };
  };

  # services.swayidle = {
  #   enable = true;
  #
  #   # Target MangoWM's graphical session
  #   # systemdTargets = [ "mango-session.target" ];
  #   # systemdTargets = [ "graphical-session.target" ];
  #
  #   # Extra arguments (e.g., -w to wait for command completion)
  #   # extraArgs = [ "-w" ];
  #
  #   timeouts = [
  #     {
  #       timeout = 300; # 5 minutes
  #       # Lock the screen
  #       command = "${pkgs.swaylock}/bin/swaylock -fF";
  #     }
  #     # {
  #     #   timeout = 600; # 10 minutes
  #     #   # Turn off display using wlr-randr (or your preferred monitor tool)
  #     #   command = "${pkgs.wlr-randr}/bin/wlr-randr --output HEADLESS-1 --off";
  #     #   resumeCommand = "${pkgs.wlr-randr}/bin/wlr-randr --output HEADLESS-1 --on";
  #     # }
  #   ];
  #
  #   events = {
  #     before-sleep = "${pkgs.swaylock}/bin/swaylock -fF";
  #     lock = "${pkgs.swaylock}/bin/swaylock -fF";
  #   };
  # };
}
