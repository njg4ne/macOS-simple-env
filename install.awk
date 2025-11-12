#!/usr/bin/awk -f
#
# install_launchenv.awk
# Run this from anywhere (as your regular user):
#   chmod +x install_launchenv.awk
#   ./install_launchenv.awk
#
# It will:
# - write an AWK-based loader to ~/.launchenv (executable, chmod 700)
# - create ~/.launchenv.csv with header and initial row HELLO,world (if not present)
# - create a one-line AppleScript that runs ~/.launchenv, compile it to an app, move it to /Applications/LaunchEnv.app
# - attempt to add LaunchEnv.app to Login Items (may require granting System Events / Automation permissions)
# - run ~/.launchenv once now to set the env vars for this session
#
BEGIN {
    # Resolve HOME
    home = ENVIRON["HOME"]
    if (home == "" ) {
        "sh -c 'echo $HOME'" | getline home
        close("sh -c 'echo $HOME'")
    }
    if (home == "" ) {
        print "ERROR: cannot determine HOME" > "/dev/stderr"
        exit 1
    }

    launchenv = home "/.launchenv"
    csv = home "/.launchenv.csv"
    applesrc = "/tmp/LaunchEnv.applescript"
    app_tmp = "/tmp/LaunchEnv.app"
    final_app = "/Applications/LaunchEnv.app"

    # --- 1) Write the AWK-based loader to ~/.launchenv ---
    # This loader is a standalone awk script (starts with #!/usr/bin/awk -f)
    # that reads ~/.launchenv.csv and runs /bin/launchctl setenv for each row.
    #
    # We'll write the file line-by-line.
    loader_file = launchenv
    # open for writing (truncate)
    # write each line explicitly to avoid complex heredocs/quoting
    print "#!/usr/bin/awk -f" > loader_file
    print "BEGIN {" >> loader_file
    print "  csv = (ENVIRON[\"HOME\"] ? ENVIRON[\"HOME\"] \"/.launchenv.csv\" : \"/dev/null\")" >> loader_file
    print "  # try to open csv; if missing -> exit with message" >> loader_file
    print "  if ((getline tmp < csv) < 0) {" >> loader_file
    print "    print \"No \" csv > \"/dev/stderr\"" >> loader_file
    print "    exit 1" >> loader_file
    print "  }" >> loader_file
    print "  close(csv)" >> loader_file
    print "  # process file line-by-line; skip header, blank lines, comments" >> loader_file
    print "  n = 0" >> loader_file
    print "  while ((getline line < csv) > 0) {" >> loader_file
    print "    n++" >> loader_file
    print "    if (n == 1) continue    # skip header row" >> loader_file
    print "    if (line ~ /^[[:space:]]*($|#)/) continue" >> loader_file
    print "    # find first comma to split name,value (value may contain commas)" >> loader_file
    print "    p = index(line, \",\")" >> loader_file
    print "    if (p == 0) {" >> loader_file
    print "      name = line" >> loader_file
    print "      value = \"\"" >> loader_file
    print "    } else {" >> loader_file
    print "      name = substr(line, 1, p-1)" >> loader_file
    print "      value = substr(line, p+1)" >> loader_file
    print "    }" >> loader_file
    print "    # trim spaces/tabs" >> loader_file
    print "    gsub(/^[ \\t]+|[ \\t]+$/, \"\", name)" >> loader_file
    print "    gsub(/^[ \\t]+|[ \\t]+$/, \"\", value)" >> loader_file
    print "    # remove surrounding double quotes if present" >> loader_file
    print "    if (name ~ /^\".*\"$/) name = substr(name, 2, length(name)-2)" >> loader_file
    print "    if (value ~ /^\".*\"$/) value = substr(value, 2, length(value)-2)" >> loader_file
    print "    # escape backslashes and double quotes for safe shell quoting" >> loader_file
    print "    gsub(/\\\\/, \"\\\\\\\\\", value)" >> loader_file
    print "    gsub(/\\\"/, \"\\\\\\\"\", value)" >> loader_file
    print "    gsub(/\\\\/, \"\\\\\\\\\", name)" >> loader_file
    print "    gsub(/\\\"/, \"\\\\\\\"\", name)" >> loader_file
    print "    cmd = \"/bin/launchctl setenv \\\"\" name \"\\\" \\\"\" value \"\\\"\"" >> loader_file
    print "    # run it and also print to stderr for visibility" >> loader_file
    print "    print cmd > \"/dev/stderr\"" >> loader_file
    print "    system(cmd)" >> loader_file
    print "  }" >> loader_file
    print "  close(csv)" >> loader_file
    print "  exit 0" >> loader_file
    print "}" >> loader_file
    close(loader_file)

    # Set permissions: chmod 700
    cmd = "/bin/chmod 700 \"" launchenv "\""
    rc = system(cmd)
    if (rc != 0) {
        print "WARNING: chmod returned non-zero (" rc ")." > "/dev/stderr"
    } else {
        print "Wrote loader: " launchenv
    }

    # --- 2) Create ~/.launchenv.csv if it does not exist ---
    cmd = "test -r \"" csv "\""
    rc = system(cmd)
    if (rc != 0) {
        print "Creating " csv
        print "name,value" > csv
        print "HELLO,world" >> csv
        close(csv)
    } else {
        print csv " already exists; leaving it alone"
    }

    # --- 3) Create AppleScript that runs the loader ---
    # The applescript will call do shell script "/Users/.../.launchenv"
    # Write to /tmp then try to compile to an app and move to /Applications.
    # Some systems may not have osacompile; handle gracefully.
    print "do shell script \"" launchenv "\"" > applesrc
    close(applesrc)
    print "Wrote AppleScript source to " applesrc

    # --- 4) Compile AppleScript to an Application bundle ---
    cmd = "/usr/bin/osacompile -o \"" app_tmp "\" \"" applesrc "\" 2>/dev/null"
    rc = system(cmd)
    if (rc != 0) {
        print "Could not compile AppleScript to app automatically (osacompile failed). You can manually create an app in Script Editor with the single line:" > "/dev/stderr"
        print "  do shell script \"" launchenv "\"" > "/dev/stderr"
        print "Installer will continue but LaunchEnv app may not be available in /Applications." > "/dev/stderr"
    } else {
        print "Compiled temporary app to " app_tmp

        # Try to move compiled app to /Applications/LaunchEnv.app
        cmd = "/bin/mv \"" app_tmp "\" \"" final_app "\" 2>/dev/null"
        rc = system(cmd)
        if (rc != 0) {
            # try with sudo
            print "Moving to /Applications requires privileges; will try sudo..." > "/dev/stderr"
            cmd = "sudo /bin/mv \"" app_tmp "\" \"" final_app "\""
            rc2 = system(cmd)
            if (rc2 != 0) {
                print "Failed to move app to /Applications. Compiled app remains at " app_tmp > "/dev/stderr"
            } else {
                print "Moved LaunchEnv app to " final_app
            }
        } else {
            print "Moved LaunchEnv app to " final_app
        }

        # Attempt to add to Login Items via System Events AppleScript
        # This may require the installer to be allowed to control System Events.
        as_cmd = "/usr/bin/osascript -e 'tell application \"System Events\" to make login item at end with properties {path:\"" final_app "\", hidden:false}' 2>/dev/null"
        rc = system(as_cmd)
        if (rc != 0) {
            print "Could not add Login Item automatically. Add " final_app " in System Settings -> General -> Login Items if desired." > "/dev/stderr"
        } else {
            print "Added LaunchEnv.app to Login Items (if System Events allowed it)."
        }
    }

    # --- 5) Run the loader once now to set variables for this session ---
    print "Running loader now to set environment variables for this session..."
    rc = system("\"" launchenv "\"")
    if (rc != 0) {
        print "Warning: running the loader returned non-zero (" rc "). Check " launchenv " and " csv " for problems." > "/dev/stderr"
    } else {
        print "Loader executed successfully."
    }

    # Final message / instructions
    print "\nINSTALL COMPLETE."
    print "Files written:"
    print "  " launchenv
    print "  " csv
    print "AppleScript source (temporary): " applesrc
    print "App location (if compiled & moved): " final_app
    print ""
    print "To test from the shell:"
    print "  /bin/launchctl getenv HELLO   # should print 'world'"
    print ""
    print "To edit or add variables, edit " csv " (rows: name,value). Then either:"
    print "  - run " launchenv " again, or"
    print "  - open /Applications/LaunchEnv.app (it runs the loader at login), or"
    print "  - log out and log back in (apps launched after login will inherit these values)."

    exit 0
}