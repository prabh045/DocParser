---
name: doc-parser
description: Decode published Google Docs coordinate tables into Unicode/ASCII art grids and work with the DocParser SwiftUI + SwiftSoup Xcode project.
---

# DocParser Skill

This skill explains how to:
1. **Decode a coordinate-table URL** (such as a published Google Doc) into the secret code formed by `(x, character, y)` coordinates.
2. **Understand, use, and modify** the `DocParser` SwiftUI macOS/iOS Xcode project.

---

## 1. Decoding a Coordinate-Table URL

### Expected Input Format
The target URL must return an HTML page (for example, a published Google Doc ending in `/pub`) containing a `<table>` with three columns per row:

| Column Index | Header | Meaning |
| :--- | :--- | :--- |
| `0` | `x-coordinate` | `0`-based horizontal column index (`Int`, left to right) |
| `1` | `Character` | Single character to render (treat empty string as `" "`) |
| `2` | `y-coordinate` | `0`-based vertical row index (`Int`, **bottom to top**) |

Example source URL:
`https://docs.google.com/document/d/e/2PACX-1vTMOmshQe8YvaRXi6gEPKKlsC6UpFJSMAk4mQjLm_u1gmHdVVTaeh7nBNFBRlui0sTZ-snGwZM4DBCT/pub`

### Decoding Algorithm
When given a URL with this format:
1. **Fetch the HTML** over HTTP (`GET`, expecting status `200` and UTF-8 HTML).
2. **Locate the first `<table>`** and extract all `<tr>` rows.
3. **Skip the header row** (`dropFirst()`).
4. **Parse each data row**:
   - Read the `<td>` cells and skip any row that does not have exactly 3 cells.
   - Parse `cells[0]` as `x: Int` and `cells[2]` as `y: Int` (skip the row if either is not a valid integer).
   - Read `cells[1]` as `character: String`; if empty, use `" "`.
5. **Build the 2D grid**:
   - Compute `maxX = max(x)` (or `0` if empty) and `maxY = max(y)` (or `0` if empty).
   - Initialize a `(maxY + 1) × (maxX + 1)` grid filled with `" "`.
   - Place each character at `grid[y][x]`.
6. **Render top-to-bottom**:
   - Reverse the row order so `y = maxY` is the top line and `y = 0` is the bottom line.
   - Join each row's characters with `""`, then join all rows with `"\n"`.
   - Always present the output inside a **monospace code block** so characters align properly.

### Worked Example
For the sample URL above, the table contains:

| `x` | `Character` | `y` |
| :---: | :---: | :---: |
| `0` | `█` | `0` |
| `0` | `█` | `1` |
| `0` | `█` | `2` |
| `1` | `▀` | `1` |
| `1` | `▀` | `2` |
| `2` | `▀` | `1` |
| `2` | `▀` | `2` |
| `3` | `▀` | `2` |

Placing these into a `3 × 4` grid (`y` from `2` down to `0`) produces:

```text
█▀▀▀
█▀▀ 
█   
```

---

## 2. Working with the `DocParser` Xcode Project

### Project Architecture
- **Entry Point** (`DocParser/DocParserApp.swift`): `DocParserApp` launches `ContentView` in a `WindowGroup`.
- **UI Layer** (`DocParser/ContentView.swift`):
  - Stores `@State private var secret = "Wait for it..."`.
  - Triggers `try? await DocParser.parseData()` inside `.task` on appearance, falling back to `"Secret is Not Available"` on error.
  - Displays `secret` inside a bidirectional `ScrollView([.horizontal, .vertical])` with `.font(.system(.body, design: .monospaced))`, `.multilineTextAlignment(.leading)`, `.fixedSize()`, and `.textSelection(.enabled)` to prevent line wrapping from distorting the grid.
- **Parser & Networking** (`DocParser/DocParser.swift`):
  - Depends on `SwiftSoup` for HTML parsing.
  - `ApiError`: `.invalidURL`, `.wrongStatusCode`, `.invalidStringData`, `.invalidURLResponse`, `.dataParseError(String)`.
  - `CharacterCoordinate`: `struct` holding `x: Int`, `y: Int`, `character: String`.
  - `DocParser.parseData(url: String = "") async throws -> String`: Fetches HTML using `URLSession.shared.data(from:)`, parses the first `<table>` with `SwiftSoup`, and returns the rendered grid string. When `url` is empty, it defaults to a built-in sample URL (`sampleUrlB`).
  - `DocParser.convertToCoordinates(from input: Elements) throws -> [CharacterCoordinate]`: Extracts `(x, character, y)` entries from `<tr>` elements.
  - `DocParser.converToGrid(from coordinates: [CharacterCoordinate]) -> String`: Builds and returns the reversed `(y = maxY ... 0)` grid string (also prints rows to stdout for debugging). Note the existing method spelling `converToGrid`.

### Guidelines When Modifying the Project
- **Preserve monospace rendering**: Keep `.font(.system(.body, design: .monospaced))` and `.fixedSize()` in `ContentView` so wide grids scroll horizontally rather than wrapping.
- **Coordinate assumptions**: `converToGrid(from:)` assumes non-negative `x` and `y` indices (`0...maxX`, `0...maxY`). Guard against negative indices if adding support for arbitrary input sources.
- **Passing a custom URL**: Pass a URL string directly to `DocParser.parseData(url: customURL)` rather than editing `sampleUrlA`/`sampleUrlB` when adding user input (e.g., a `TextField` in `ContentView`).
- **Concurrency & Dependencies**: Keep using Swift `async/await` (`URLSession.shared.data(from:)`) and `SwiftSoup` rather than introducing Combine.
- **Verification**: After editing Swift files, validate diagnostics and build using Xcode's build tools (`BuildProject` / `XcodeRefreshCodeIssuesInFile`).
