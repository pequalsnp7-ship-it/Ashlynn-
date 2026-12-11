# ChatGPT Library integration boundary and import workflow

The external MCP server in this repository cannot directly invoke ChatGPT's internal Files/Library connector. That connector is available inside ChatGPT sessions, not as a public endpoint or token that this server can call. Do not invent an API key, scrape private UI, or claim live synchronization.

## Supported workflow
1. In ChatGPT, use the connected Files/Library tools to search and retrieve relevant project files.
2. Materialize/export the files through the supported ChatGPT file workflow into a user-controlled local directory.
3. Set `ASHLYNN_CORPUS_ROOT` to that directory.
4. Connect the local MCP server by stdio to an MCP-compatible client. It can then list, read, and search the local mirror.
5. To update the mirror, repeat the authorized export/materialization step. The server is read-only and does not sync changes back to ChatGPT Library.

## What ChatGPT can do in-session
ChatGPT can search its Library and retrieve file content through the Files connector, then explicitly commit selected artifacts or normalized snapshots into this private GitHub repository using the connected GitHub integration. Each import should record source filename, Library reference, retrieval date, and SHA-256 if available. Never claim that the entire Library was mirrored unless a complete inventory and checksum manifest confirm it.

## Security
Keep the mirror limited to project artifacts. Do not copy secrets, credentials, personal records, or unrelated files into the repository. Even though the repository is private, use least privilege and avoid secret material.
