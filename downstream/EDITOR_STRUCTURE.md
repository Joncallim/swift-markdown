# A read-only view for the editor

The [private acceptance run](https://github.com/Joncallim/mostlytext/issues/8#issuecomment-8213928898)
found that converting an entire mixed Markdown file into editable nodes and
walking the result twice took longer than the 150 ms budget for parsing.

This change starts at `72e0f16233a46b247c115ef5e678a0671f7e64eb` on
`fix/parser-reference-definitions`. The C parser stays at
`ff6d22e5eeacccf38a8276b27ddb9dc31ab16f5a`. The package graph, licences and
notice text stay the same.

## What the editor can read

The MostlyText SPI provides a full document structure with the ranges, kinds,
heading text, code, table sizes, link targets, images and reference uses that
the editor needs. Swift owns all returned values. It cannot render HTML from
the structure or use it to edit the parser tree. The ordinary Document API
remains available for rendering, opted-in directives and other consumers.

The common parser owner registers the same extensions and frees the iterator,
tree and parser after either read. A projection walks siblings without moving
the main iterator. Unknown syntax goes through the regular converter.
Extension names still distinguish checkboxes from ordinary items. The extra
table body level preserves nesting depth. Individual row and synthetic body
coordinates are unused. Rich heading text comes from the existing converter.
The client must keep both conversion and disposal on its large-stack worker.

## What to verify

Compare the read-only tree with Document across newlines, rich headings,
tables, task lists, code, links, images, actual reference uses and incomplete
syntax. Preserve directive document semantics and missing reference authority.
Run the full fork suite in both configurations with the locked C revision.
The client must verify source mapping, bounded depth, derived content and the
separate end-to-end timing budget on its chosen revision.
