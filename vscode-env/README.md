# Using this fork from the Julia VS Code extension

This fork adds the option `align_matrix_columns` (see `docs/src/formatting_options.md`).
The Julia VS Code extension bundles its own JuliaFormatter and has no setting to choose
another one, so the fork is put in front of the bundled copy on the language server's
`LOAD_PATH`. Nothing inside the installed extension is modified.

## How it is wired up

1. `vscode-env/` is a Julia environment holding this fork, installed from GitHub
   (`https://github.com/kinsky-main/JuliaFormatter.jl`, branch `align-matrix-columns`), and
   its dependencies, pinned to the versions the extension bundles (CommonMark 1.0.4,
   Glob 1.5.0, JuliaSyntax 1.0.2, PrecompileTools 1.2.1, Preferences 1.6.0).
   The language server therefore runs what is pushed, not the local working copy. After
   pushing a change to the branch, pull it in with
   `julia +release --project=vscode-env -e 'using Pkg; Pkg.update("JuliaFormatter")'`.
2. `vscode-env/load_fork.jl` does `pushfirst!(LOAD_PATH, @__DIR__)`.
3. A juliaup channel starts Julia with that file preloaded:

   ```powershell
   juliaup link jlfmt-ls "$env:LOCALAPPDATA\Microsoft\WindowsApps\julia.exe" -- +release -L C:\Users\Wenzel\JuliaFormatter.jl\vscode-env\load_fork.jl
   ```

   It points at the juliaup launcher with `+release`, so it follows `juliaup update`.
4. VS Code user setting (only the language server uses this channel; the REPL does not):

   ```json
   "julia.languageServerJuliaupChannel": "jlfmt-ls"
   ```

   The user setting also applies to Remote-SSH windows, where the channel does not exist
   (the extension then tries `juliaup add jlfmt-ls` and fails). Each remote host therefore
   overrides it in `~/.vscode-server/data/Machine/settings.json`:
   `"julia.languageServerJuliaupChannel": "release"` (done for landau/kapitsa).
5. The extension reads `JuliaFormat.toml` (not `.JuliaFormatter.toml`) from the workspace:

   ```toml
   style = "minimal"

   [options]
   align_matrix_columns = true
   ```

After changing any of this, or updating the fork as in step 1, run "Julia: Restart Language
Server" (or reload the window). The first start after a source change precompiles for a few minutes.

To check which formatter the server runs, see Output -> "Julia Language Server": it logs
`using jlfmt-ls as LS channel`. A `JuliaFormat.toml` diagnostic "Invalid format option
`align_matrix_columns`" means the bundled formatter is in use.

## When the Julia extension updates

Nothing has to be reinstalled: the setting and the channel survive extension updates. But
the fork then shadows whatever JuliaFormatter the new extension bundles, so:

1. Look up the bundled versions:
   `~\.vscode\extensions\julialang.language-julia-*\scripts\packages\<Pkg>\Project.toml`
   for JuliaFormatter, CommonMark, Glob, JuliaSyntax, PrecompileTools, Preferences.
2. If JuliaFormatter moved on, rebase this branch onto the matching upstream tag
   (`git fetch origin --tags; git rebase v<new>`; `origin` is upstream, `fork` is the
   GitHub fork), run the tests (`julia --project=. -e 'using Pkg; Pkg.test()'`), push to
   `fork`, and update as in step 1 above.
3. If a dependency version changed, update the pins:
   `julia --project=vscode-env -e 'using Pkg; Pkg.free("JuliaSyntax"); Pkg.add(name="JuliaSyntax", version="<new>"); Pkg.pin("JuliaSyntax")'`
4. Restart the language server.

If the language server fails to start after an update, revert (below) to get going again.

## Reverting to the stock formatter

1. Remove `"julia.languageServerJuliaupChannel": "jlfmt-ls"` from the VS Code user settings
   (`%APPDATA%\Code\User\settings.json`); the language server restarts on the default
   `release` channel with the bundled JuliaFormatter.
2. Optionally `juliaup remove jlfmt-ls`.
   The first start after switching (either way) recompiles the language server for a few
   minutes, because both variants share one precompile cache slot.
3. Remove `align_matrix_columns` from `JuliaFormat.toml` (the stock formatter flags it as
   an invalid option).
