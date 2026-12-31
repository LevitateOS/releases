// login-screen-bloodloss by itself, between two system releases (`cargo xtask release app-update`, 2026-12-31).
const RECIPE_API = 1;
const NEEDS = #{
    outputs: #{ system: "directory" },
    network: ["github.com:443", "release-assets.githubusercontent.com:443", "objects.githubusercontent.com:443"],
    network_max_bytes: 16777216,
    timeout_secs: 1800,
};

const ABOUT = #{
    kind: "system",
    category: "utilities",
    libc: ["glibc"],
    systems: ["bloodloss"],
    details: "reclogin, the login screen of BLOODLOSS: it lists the people who use this computer, asks for the password through the system's own login rules, and starts the desktop they choose. It draws straight to the screen, on console 7; the text logins on consoles 1 to 6 stay. Removing it leaves the text logins.",
    homepage: "https://github.com/LevitateOS/reclogin",
    license: "(MIT OR Apache-2.0) AND OFL-1.1",
    steps: #{
        download: "Downloads the pinned BLOODLOSS login-screen prebuilt archive and checks its SHA-256.",
        build: "Unpacks it and keeps the programs, the login page, the login rules (PAM), the settings file, the service, the accounts, the BLOODLOSS brand files and the guest session's files.",
        install: "Publishes the system tree for Recipe to write into the system root, with a receipt, and starts the login screen at boot.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "login-screen-bloodloss", version: "2026.12.31", description: "reclogin, the login screen of BLOODLOSS" };

let deps = ["desktop-libs"];

const SOURCES = #{
    glibc: #{
        url: "https://github.com/LevitateOS/prebuilt/releases/download/login-screen-6787484e4c999620/login-screen-bloodloss.tar.gz",
        sha256: "4ad78821a3b5dd8cb70d0c029e189d4f4727367d944b00c25a13021d221e7ee5",
        strip: false,
        libc: "glibc",
    },
};

const ACCOUNTS = #{
    glibc: [
        "u reclogin - 'reclogin login screen' - -",
        "g guest 60600",
        "u guest 60600:60600 'Guest' /run/reclogin/guest /bin/bash",
        "u reclogin-sweep 60601 'reclogin guest sweep' - -",
    ],
};

const PLACED = [
    ["usr/bin/reclogind", 0o755],
    ["usr/bin/reclogin-greeter", 0o755],
    ["usr/bin/reclogin-page", 0o755],
    ["etc/pam.d/reclogin", 0o644],
    ["etc/pam.d/reclogin-autologin", 0o644],
    ["etc/reclogin.conf", 0o644],
    ["usr/lib/sysusers.d/reclogin.conf", 0o644],
    ["usr/share/reclogin/brand.json", 0o644],
    ["usr/share/licenses/reclogin/LICENSE-MIT", 0o644],
    ["usr/share/licenses/reclogin/LICENSE-APACHE", 0o644],
    ["usr/share/licenses/reclogin/THIRD-PARTY-LICENSES.txt", 0o644],
    ["usr/share/reclogin/page/page.html", 0o644],
    ["usr/share/reclogin/page/page.css", 0o644],
    ["usr/share/reclogin/backgrounds/eye-2x.png", 0o644],
    ["usr/share/reclogin/backgrounds/eye.png", 0o644],
    ["usr/share/reclogin/fonts/BloodLossClock.ttf", 0o644],
    ["usr/share/reclogin/fonts/BloodLossSerif.ttf", 0o644],
    ["usr/share/reclogin/fonts/Inter-Regular.ttf", 0o644],
    ["usr/share/reclogin/fonts/JetBrainsMono.ttf", 0o644],
    ["usr/share/reclogin/fonts/OFL-Inter.txt", 0o644],
    ["usr/share/reclogin/fonts/OFL-JetBrainsMono.txt", 0o644],
    ["usr/share/reclogin/fonts/OFL-Playfair.txt", 0o644],
    ["etc/pam.d/reclogin-guest", 0o644],
    ["etc/security/limits.d/50-reclogin-guest.conf", 0o644],
    ["etc/ssh/sshd_config.d/50-reclogin-guest.conf", 0o644],
    ["usr/share/polkit-1/rules.d/00-reclogin-guest.rules", 0o644],
    ["usr/libexec/reclogin/reclogin-guest-notice", 0o755],
    ["usr/share/reclogin/guest-home/.config/autostart/reclogin-guest-notice.desktop", 0o644],
    ["usr/lib/systemd/system/reclogin.service", 0o644],
    ["usr/lib/systemd/system/user@60600.service.d/50-reclogin-guest.conf", 0o644],
];

fn build(src, out) {
    for file in PLACED {
        let from = join_path(src.glibc, file[0]);
        if !is_file(from) { throw "the prebuilt login screen lacks /" + file[0]; }
        let dest = join_path(out, file[0]);
        mkdir(dirname(dest));
        copy_file(from, dest);
        target_mode(out, file[0], file[1]);
    }
    start_at_boot(out);
}

fn start_at_boot(out) {
    let unit = "usr/lib/systemd/system/reclogin.service";
    if !read_file(join_path(out, unit)).contains("Alias=display-manager.service") {
        throw "login-screen: /" + unit + " no longer names display-manager.service as its alias";
    }
    put_link(out, "etc/systemd/system/display-manager.service", "/" + unit);
}
