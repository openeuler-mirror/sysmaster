# This directory contains the source code for the mkdocs website

English | [简体中文](./README.md)

Local preview: Run `mkdocs serve` in the root directory.

- `index.md` defines the **Home** tab, while the `design` directory defines the **Design** tab. You can add more tabs by creating new directories.
- The `assets` directory at each level is used to store images and other resources corresponding to the Markdown files within that same level.
- Creating a Markdown file within any level will automatically generate a web page, and the page title will be derived from the first-level heading (#) of the file. You can add a prefix to file names to sort how pages are displayed:
`00-Architecture, 01-Modules and Libraries, 02-Components, 03-Others`
- Refer to `index.md` for instructions on how to hide the navigation and Table of Contents (TOC) bars. If a file uses specialized Markdown syntax, please add its corresponding installation commands to `deploy-gh-pages.sh`.
- If a directory does not contain any Markdown files (`.md`), the files within that directory will not be displayed on the website (just like this README file).
- Other files and directories within a given level are generally related to the Markdown files located in that same directory level.
