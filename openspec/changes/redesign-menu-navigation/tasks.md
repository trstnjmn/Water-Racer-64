# Tasks

## 1. Navigation contract

- [ ] 1.1 Add the shared navigation helper with accept/back actions and back-target tracking; verify each menu can name its back target.
- [ ] 1.2 Migrate all menus to the helper; verify accept and back work identically with keyboard, mouse and gamepad.

## 2. Focus and transitions

- [ ] 2.1 Unify focus highlighting and release on hide; verify hidden menus keep neither focus nor input.
- [ ] 2.2 Ensure transitions never leave two menus visible or input-active; verify with a headless check.
- [ ] 2.3 Verify locale refresh after navigation; verify all screens use the current language.

## 3. Visual refresh and verification

- [ ] 3.1 Apply theme-component spacing, hierarchy, motion and the arcade accent palette; verify `docs/DESIGN_SYSTEM.md` documents the palette extension and conventions.
- [ ] 3.2 Run both smoke suites and `openspec validate redesign-menu-navigation --strict`; verify all commands exit zero.
