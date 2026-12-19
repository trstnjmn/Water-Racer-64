# Spec Delta

## ADDED Requirements

### Requirement: Unified menu navigation model
All menus MUST use the same accept and back actions, the same focus highlighting and a documented back target, regardless of which screen opened them.

#### Scenario: Same accept action everywhere
- **GIVEN** any menu is visible
- **WHEN** the player uses the accept action with keyboard, mouse or gamepad
- **THEN** the currently highlighted control is activated

#### Scenario: Same back action everywhere
- **GIVEN** any menu is visible
- **WHEN** the player uses the back action
- **THEN** the menu closes and its documented back target becomes visible

#### Scenario: Consistent focus presentation
- **WHEN** focus moves between controls in any menu
- **THEN** the same highlight treatment is used and the focused control is visible

### Requirement: Predictable menu transitions
Transitions between menus MUST be visually consistent and MUST NOT leave two menus visible or input-active at once.

#### Scenario: Overlapping screens
- **WHEN** a menu opens another menu
- **THEN** the previous menu is hidden and releases input and focus before the new one becomes active

#### Scenario: Locale refresh after navigation
- **WHEN** menus are navigated after a language switch
- **THEN** every newly shown screen uses the current language
