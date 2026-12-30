# Home server: the home-server folder, its first-boot setup, and the firewall.
#
# The folder is private, so it is not in this repo. build.sh copies it onto
# the ISO when HOME_SERVER_DIR is set. Without it the server still installs,
# and the setup starts as soon as the folder is copied to ~/home-server.

install_homeserver() {
    is_server || return 0
    local t=$ARTIXY_TARGET u=${CFG[username]} net port
    header "Setting up the home server"

    if [[ -d $ARTIXY_SHARE/home-server ]]; then
        cp -r "$ARTIXY_SHARE/home-server" "$t/home/$u/home-server"
        in_target chown -R "$u:$u" "/home/$u/home-server"
    else
        note "Home server: copy the home-server folder to /home/$u/home-server; it sets itself up within a minute"
    fi

    install -Dm755 "$ARTIXY_SHARE/bin/artixy-home-server" "$t/usr/local/bin/artixy-home-server"
    mkdir -p "$t/etc/artixy" "$t/etc/runit/sv/artixy-home-server/log" "$t/var/log/artixy-home-server"
    {
        echo "# Written by artixy-install. Read by artixy-home-server."
        echo "HOME_SERVER_USER=$u"
        echo "HOME_SERVER_TZ=${CFG[timezone]}"
    } > "$t/etc/artixy/home-server.conf"
    cat > "$t/etc/runit/sv/artixy-home-server/run" <<'RUN'
#!/bin/sh
exec 2>&1
exec /usr/local/bin/artixy-home-server
RUN
    cat > "$t/etc/runit/sv/artixy-home-server/log/run" <<'RUN'
#!/bin/sh
exec svlogd -tt /var/log/artixy-home-server
RUN
    chmod 755 "$t/etc/runit/sv/artixy-home-server/run" "$t/etc/runit/sv/artixy-home-server/log/run"

    # SSH and Home Assistant, from the home network only. Docker opens the
    # MQTT port itself, past ufw; every MQTT account has a password.
    for net in 192.168.0.0/16 10.0.0.0/8; do
        for port in 22 8123; do
            in_target ufw allow from "$net" to any port "$port" proto tcp ||
                warn "could not open port $port to $net; after the first boot run: sudo ufw allow from $net to any port $port proto tcp"
        done
    done

    note "Home server: open http://${CFG[hostname]}.local:8123 a few minutes after the first boot (progress: sudo tail -f /var/log/artixy-home-server/current)"
    note "Home server: the passwords it made are in ~/home-server/.env"
}
