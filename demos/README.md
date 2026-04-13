# Demos

Short [VHS](https://github.com/charmbracelet/vhs) recordings of the workflow
in action. The `.tape` scripts are deterministic — regenerate the SVG/GIF any
time the UX changes with:

```bash
vhs demos/install.tape
vhs demos/pr-ready.tape
vhs demos/pr-reviewer.tape
```

Outputs land next to each tape as `.gif` (preview) and `.cast` (asciinema
JSON for high-fidelity embedding).

## Why VHS instead of live asciinema

- Deterministic: same keystrokes every run, no stale recordings from a
  different shell prompt.
- Versioned: tape scripts live in git; demos evolve with the code.
- Portable output: GIF for GitHub rendering, `.cast` for asciinema.org
  embeds, MP4/WebM if needed.

## Embedding in README

Once generated, point the README at the GIF:

```markdown
![install demo](demos/install.gif)
```

Or upload `.cast` files to asciinema.org and embed the SVG player badge.
