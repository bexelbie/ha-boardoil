## 1.11.0

- Improve touch drag and drop and rearrange board and card controls on small
  screens.
- Add board import and export, partial card updates, and more search filters to
  MCP. Expose style presets and show styled card previews in supported clients.
- Fix profile pictures not appearing in some views.

**Before upgrading:** This update migrates the database, and BoardOil no longer
creates automatic pre-migration backups. Take a Home Assistant backup that
includes BoardOil. To roll back, restore that backup and run the version you
upgraded from.

[Upstream release notes](https://github.com/dozigden/boardoil/releases/tag/v1.11.0)

## 1.10.0

- Add board soft-delete, with restoration from system administration for 10 days
  before automatic purge. Manual early purge is also available.
- Add board deletion through MCP.
- Improve slick rendering across browsers, including Safari, and add an optional
  Liquid effect.
- Add a card-edit mini-map when viewing slicks and quick theme switching.
- Fix leftover files from failed MCP attachment uploads.

This update migrates the database. Back up the complete app data before upgrading.
To roll back, restore that backup together with the previous app version.

[Upstream release notes](https://github.com/dozigden/boardoil/releases/tag/v1.10.0)

## 1.9.0

- Add full-editor card creation and more consistent form validation.
- Expand MCP support with diagnostics, bulk delete/archive, and board reordering.
- Fix Safari tab restoration and large slicks, and improve archived slick restoration.
- Repair tag normalization and enforce unique user email addresses.

This update migrates the database and can merge duplicate tags or rename duplicate
email addresses. Back up the complete app data before upgrading. To roll back,
restore that backup together with the previous app version.

[Upstream release notes](https://github.com/dozigden/boardoil/releases/tag/v1.9.0)

## 1.8.0

- Add checklist progress, comment editing, and clearer feedback for remote updates.
- Add scheduled database maintenance and a server timezone setting.
- Expand MCP support for boards, columns, and card types.
- Improve attachment downloads, keyboard navigation, and reconnecting after sleep.
- Update dependencies and container bases; revise authentication and anti-forgery handling.

This update migrates the database. Back up the complete app data before upgrading;
restore that backup together with the previous app version if rollback is needed.

[Upstream release notes](https://github.com/dozigden/boardoil/releases/tag/v1.8.0)

## 1.7.0

- Update BoardOil to 1.7.0.

[Upstream release notes](https://github.com/dozigden/boardoil/releases/tag/v1.7.0)
