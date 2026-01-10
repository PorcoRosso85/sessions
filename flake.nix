{
  description = "repo-sessions: Select repo and attach via zmx with tools";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-25.11";
  };

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      lib = nixpkgs.lib;
    in
    {
      packages = lib.genAttrs systems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          repo-sessions = pkgs.writeShellApplication {
            name = "repo-sessions";
            text = builtins.readFile ./bin/repo-sessions;
          };
        }
      );

      apps = lib.genAttrs systems (system: {
        repo-sessions = {
          type = "app";
          program = "${self.packages.${system}.repo-sessions}/bin/repo-sessions";
        };
        default = self.apps.${system}.repo-sessions;
      });

      checks = lib.genAttrs systems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          repoSessionsApp = self.packages.${system}.repo-sessions;
        in
        {
          apps-wireup = pkgs.stdenv.mkDerivation {
            name = "test-apps-wireup";
            src = self;
            dontBuild = true;
            dontConfigure = true;
            dontUnpack = true;
            installPhase = ''
              SCRIPT=${repoSessionsApp}/bin/repo-sessions
              OUTPUT=$($SCRIPT --help 2>&1 || true)
              if echo "$OUTPUT" | grep -q "Usage:"; then
                echo "PASS: apps-wireup"
                touch $out
              else
                echo "FAIL: apps-wireup"
                exit 1
              fi
            '';
          };

          bb-red-session-attach = pkgs.stdenv.mkDerivation {
            name = "test-bb-red-session-attach";
            src = self;
            dontBuild = true;
            dontConfigure = true;
            dontUnpack = true;
            installPhase = ''
                            mkdir -p $out/bin
                            cat > $out/bin/zmx << 'MOCK_ZMX'
              #!/bin/sh
              echo "ZMX_CALLED: $*" >&2
              MOCK_ZMX
                            chmod +x $out/bin/zmx

                            SCRIPT=${repoSessionsApp}/bin/repo-sessions
                            PATH="$out/bin:$PATH" OUTPUT=$($SCRIPT --repo test-repo --session test-session 2>&1 || true)
                            if echo "$OUTPUT" | grep -q "ZMX_CALLED: attach test-session"; then
                              echo "PASS: bb-red-session-attach"
                              touch $out
                            else
                              echo "FAIL: bb-red-session-attach - expected 'zmx attach test-session'"
                              echo "Output was: $OUTPUT"
                              exit 1
                            fi
            '';
          };

          bb-red-tool-lazygit = pkgs.stdenv.mkDerivation {
            name = "test-bb-red-tool-lazygit";
            src = self;
            dontBuild = true;
            dontConfigure = true;
            dontUnpack = true;
            installPhase = ''
                            mkdir -p $out/bin
                            cat > $out/bin/zmx << 'MOCK_ZMX'
              #!/bin/sh
              echo "ZMX_CALLED: $*" >&2
              MOCK_ZMX
                            chmod +x $out/bin/zmx

                            SCRIPT=${repoSessionsApp}/bin/repo-sessions
                            PATH="$out/bin:$PATH" OUTPUT=$($SCRIPT --repo test-repo --session test-session --tool lazygit 2>&1 || true)
                            if echo "$OUTPUT" | grep -q "ZMX_CALLED: attach test-session bash -lc cd" && echo "$OUTPUT" | grep -q "lazygit"; then
                              echo "PASS: bb-red-tool-lazygit"
                              touch $out
                            else
                              echo "FAIL: bb-red-tool-lazygit - expected 'zmx attach <session> bash -lc cd <path> && lazygit'"
                              echo "Output was: $OUTPUT"
                              exit 1
                            fi
            '';
          };

          bb-red-tool-opencode = pkgs.stdenv.mkDerivation {
            name = "test-bb-red-tool-opencode";
            src = self;
            dontBuild = true;
            dontConfigure = true;
            dontUnpack = true;
            installPhase = ''
                            mkdir -p $out/bin
                            cat > $out/bin/zmx << 'MOCK_ZMX'
              #!/bin/sh
              echo "ZMX_CALLED: $*" >&2
              MOCK_ZMX
                            chmod +x $out/bin/zmx

                            SCRIPT=${repoSessionsApp}/bin/repo-sessions
                            PATH="$out/bin:$PATH" OUTPUT=$($SCRIPT --repo test-repo --session test-session --tool opencode 2>&1 || true)
                            if echo "$OUTPUT" | grep -q "ZMX_CALLED: attach test-session" && echo "$OUTPUT" | grep -q "opencode"; then
                              echo "PASS: bb-red-tool-opencode"
                              touch $out
                            else
                              echo "FAIL: bb-red-tool-opencode - expected 'zmx attach <session>' with 'opencode'"
                              echo "Output was: $OUTPUT"
                              exit 1
                            fi
            '';
          };

          ensure-precreates-sessions = pkgs.stdenv.mkDerivation {
            name = "test-ensure-precreates-sessions";
            src = self;
            dontBuild = true;
            dontConfigure = true;
            dontUnpack = true;
            installPhase = ''
                            mkdir -p $out/bin
                            cat > $out/bin/zmx << 'MOCK_ZMX'
              #!/bin/sh
              # Mock zmx that supports 'run' command (v0.2.0+)
              # - 'run --help' exits 0 (for zmx_resolve check)
              # - 'run <session> <cmd>' logs call
              # - No args (help only) exits 1 (failfast)

              if [[ "$1" == "run" && "$2" == "--help" ]]; then
                exit 0
              fi

              if [[ -z "$1" ]]; then
                echo "Error: zmx requires a command" >&2
                exit 1
              fi

              echo "ZMX_CALLED: $*" >&2
              MOCK_ZMX
                            chmod +x $out/bin/zmx

                            mkdir -p $out/repos/repo-a/.git
                            mkdir -p $out/repos/repo-b/.git
                            mkdir -p $out/repos/repo-c/.git

                            SCRIPT=${repoSessionsApp}/bin/repo-sessions
                            export PATH="$out/bin:$PATH"
                            export RS_REPO_ROOT="$out/repos"
                            export RS_ENSURE_ONLY="1"
                            OUTPUT=$($SCRIPT --ensure 2>&1 || true)

                            RUN_COUNT=$(echo "$OUTPUT" | grep -c "ZMX_CALLED: run" || true)
                            ATTACH_COUNT=$(echo "$OUTPUT" | grep -c "ZMX_CALLED: attach" || true)

                            if [[ "$RUN_COUNT" -eq 3 ]]; then
                              echo "PASS: ensure-precreates-sessions - run called 3 times (once per repo)"
                            else
                              echo "FAIL: ensure-precreates-sessions - expected 3 run calls, got $RUN_COUNT"
                              echo "Output was: $OUTPUT"
                              exit 1
                            fi

                            if [[ -z "$ATTACH_COUNT" ]] || [[ "$ATTACH_COUNT" -eq 0 ]]; then
                              echo "PASS: ensure-precreates-sessions - attach not called during ensure"
                            else
                              echo "FAIL: ensure-precreates-sessions - attach should not be called during ensure, got $ATTACH_COUNT"
                              echo "Output was: $OUTPUT"
                              exit 1
                            fi

                            touch $out
            '';
          };

          failfast-when-zmx-run-missing = pkgs.stdenv.mkDerivation {
            name = "test-failfast-when-zmx-run-missing";
            src = self;
            dontBuild = true;
            dontConfigure = true;
            dontUnpack = true;
            installPhase = ''
                            mkdir -p $out/bin
                            cat > $out/bin/zmx << 'MOCK_ZMX_OLD'
              #!/bin/sh
              # Mock zmx v0.1.1 - does NOT support 'run' command
              if [[ "$1" == "run" ]]; then
                echo "Error: unknown command 'run'" >&2
                exit 1
              fi
              echo "zmx - session persistence for terminal processes" >&2
              echo "" >&2
              echo "Usage: zmx <command> [args]" >&2
              echo "" >&2
              echo "Commands:" >&2
              echo "  [a]ttach <name> [command...]  Create or attach to a session" >&2
              echo "  [d]etach                      Detach all clients from current session" >&2
              echo "  [l]ist                        List active sessions" >&2
              echo "  [k]ill <name>                 Kill a session and all attached clients" >&2
              echo "  [v]ersion                     Show version information" >&2
              echo "  [h]elp                        Show this help message" >&2
              exit 1
              MOCK_ZMX_OLD
                            chmod +x $out/bin/zmx

                            SCRIPT=${repoSessionsApp}/bin/repo-sessions
                            export PATH="$out/bin:$PATH"
                            EXIT_CODE=0
                            OUTPUT=$($SCRIPT --repo test-repo 2>&1) || EXIT_CODE=$?

                            if [[ "$EXIT_CODE" -ne 0 ]]; then
                              echo "PASS: failfast-when-zmx-run-missing - non-zero exit code ($EXIT_CODE)"
                            else
                              echo "FAIL: failfast-when-zmx-run-missing - expected non-zero exit code, got 0"
                              echo "Output was: $OUTPUT"
                              exit 1
                            fi

                            if echo "$OUTPUT" | grep -q "zmx does not support 'run' command"; then
                              echo "PASS: failfast-when-zmx-run-missing - error message about run command"
                            else
                              echo "FAIL: failfast-when-zmx-run-missing - expected error about 'run' command"
                              echo "Output was: $OUTPUT"
                              exit 1
                            fi

                            if echo "$OUTPUT" | grep -q "nix build"; then
                              echo "PASS: failfast-when-zmx-run-missing - bootstrap instructions shown"
                            else
                              echo "FAIL: failfast-when-zmx-run-missing - expected bootstrap instructions"
                              echo "Output was: $OUTPUT"
                              exit 1
                            fi

                            touch $out
            '';
          };

          ensure-no-fzf = pkgs.stdenv.mkDerivation {
            name = "test-ensure-no-fzf";
            src = self;
            dontBuild = true;
            dontConfigure = true;
            dontUnpack = true;
            installPhase = ''
              mkdir -p $out/bin
              cat > $out/bin/zmx << 'MOCK_ZMX'
              #!/bin/sh
              echo "ZMX_CALLED: $*" >&2
              MOCK_ZMX
              chmod +x $out/bin/zmx

              cat > $out/bin/fzf << 'MOCK_FZF'
              #!/bin/sh
              echo "FAIL: ensure-no-fzf - fzf should not be called during --ensure" >&2
              exit 1
              MOCK_FZF
              chmod +x $out/bin/fzf

              mkdir -p $out/repos/repo-a/.git

              SCRIPT=${repoSessionsApp}/bin/repo-sessions
              export PATH="$out/bin:$PATH"
              export RS_REPO_ROOT="$out/repos"
              export RS_ENSURE_ONLY="1"
              OUTPUT=$($SCRIPT --ensure 2>&1 || true)

              if echo "$OUTPUT" | grep -q "FAIL: ensure-no-fzf - fzf should not be called"; then
                echo "FAIL: ensure-no-fzf - fzf was called during --ensure"
                echo "Output was: $OUTPUT"
                exit 1
              else
                echo "PASS: ensure-no-fzf - fzf not called during --ensure"
                touch $out
              fi
            '';
          };

          ensure-applies-session-prefix = pkgs.stdenv.mkDerivation {
            name = "test-ensure-applies-session-prefix";
            src = self;
            dontBuild = true;
            dontConfigure = true;
            dontUnpack = true;
            installPhase = ''
              mkdir -p $out/bin
              cat > $out/bin/zmx << 'MOCK_ZMX'
              #!/bin/sh
              echo "ZMX_CALLED: $*" >&2
              MOCK_ZMX
              chmod +x $out/bin/zmx

              mkdir -p $out/repos/repo-a/.git

              SCRIPT=${repoSessionsApp}/bin/repo-sessions
              export PATH="$out/bin:$PATH"
              export RS_REPO_ROOT="$out/repos"
              export RS_ENSURE_ONLY="1"
              OUTPUT=$($SCRIPT --ensure --session-prefix "prod" 2>&1 || true)

              if echo "$OUTPUT" | grep -q "ZMX_CALLED: run prod-repo-a"; then
                echo "PASS: ensure-applies-session-prefix - session prefix applied"
                touch $out
              else
                echo "FAIL: ensure-applies-session-prefix - expected 'run prod-repo-a'"
                echo "Output was: $OUTPUT"
                exit 1
              fi
            '';
          };
        }
      );
    };
}
