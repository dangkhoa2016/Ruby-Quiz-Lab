# UI Icons

Add custom icons by dropping SVG files in this folder.

- File name becomes icon name:
  - `app/assets/icons/ui/user-plus.svg` -> `ui_icon("user-plus")`
- Keep a single root `<svg>` element in each file.
- You can still pass classes/options from views:
  - `<%= ui_icon("user-plus", classes: "w-5 h-5 text-indigo-500", aria_hidden: "true") %>`

Notes:
- Rendering is handled by `IconHelper` in `app/helpers/icon_helper.rb`.
- In production/test, icon files are cached in memory after first read.
- In production/test, rendered variants (`name + classes + options`) are cached in memory too.
- In development, cache auto-refreshes when icon files change.
- To add a new icon, create a new SVG file here with the same name you call in `ui_icon`.
