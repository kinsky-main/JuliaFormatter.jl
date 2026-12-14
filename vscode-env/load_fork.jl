# Loaded with `julia -L` by the juliaup channel that the Julia VS Code extension uses for
# its language server (see README.md in this folder). It puts this environment in front
# of the language server's own one, so that `JuliaFormatter` is loaded from this fork
# instead of the copy bundled with the extension.
pushfirst!(LOAD_PATH, @__DIR__)
