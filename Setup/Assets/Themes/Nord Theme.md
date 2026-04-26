# N O R D Y M A N

Minimalist • Nordic • Professional • Eye-Friendly

## About the Project

- Nordyman is an enterprise-grade syntax highlighting and editor theme designed for prolonged focus and professional software development.
- Purpose:
  - Provide a clean, aesthetic, and highly readable environment that reduces eye strain during long coding sessions.
  - Balance contrast ratios and semantic color mapping so code remains the primary focus.
- Scope:
  - Expansive, specialized adaptation of the Nord palettes.
  - Extends into comprehensive, enterprise-level GTK Source View implementations and beyond.

## Copyright & Authorship

- Nordyman Theme Implementation & Custom Rulesets
- Copyright © 2026 Sileosec Private Limited.
- Authored and maintained by Sileosec Private Limited.
- Note: The original Nord color palette and naming conventions remain the intellectual property of their respective creators. Nordyman is an independent, derivative implementation celebrating their design philosophy.

## Nord Theme

- Polar Night: `#1d212a`, `#2e3440`, `#3b4252`, `#434c5e`, `#4c566a`  
- Snow Storm: `#d8dee9`, `#e5e9f0`, `#eceff4`  
- Frost: `#8fbcbb`, `#88c0d0`, `#81a1c1`, `#5e81ac`  
- Aurora: `#bf616a`, `#d08770`, `#ebcb8b`, `#a3be8c`, `#b48ead`

## Nord Theme Color Identification

```
Nord0  = #1A232B (Sea Darker - Used for best contrast / Editor Background)
Nord0  = #1d212a (Darker - Used for better contrast / Editor Background)
Nord0  = #2e3440 (Base Official Dark Color by Nord Theme)
Nord1  = #3b4252
Nord2  = #434c5e
Nord3  = #4c566a
Nord3  = #646E82 (Ligher - Used for comments)
Nord4  = #d8dee9
Nord5  = #e5e9f0
Nord6  = #eceff4
Nord7  = #8fbcbb
Nord8  = #88c0d0
Nord9  = #81a1c1
Nord10 = #5e81ac
Nord11 = #bf616a
Nord12 = #d08770
Nord13 = #ebcb8b
Nord14 = #a3be8c
Nord15 = #b48ead
```

## Nord Theme Color Categories and Properties

- Polar Night
  - Four darker colors commonly used for base elements like backgrounds or text color in bright ambiance designs.
- Snow Storm
  - Three bright colors commonly used for text colors or base UI elements in bright ambiance designs.
  - Shading ambiance styles:
    1. bright to dark (recommended)
       - Use `nord6` as base, highlight with `nord5` and `nord4`.
    2. dark to bright (semi-light)
       - Use `nord4` as base, highlight with `nord5` and `nord6`.
  - Documentation references the bright-to-dark style; reverse order for dark-to-bright.
- Frost
  - Heart palette: four bluish colors for primary UI components, text highlighting, and essential syntax elements.
  - Same usage for dark & bright ambiances.
- Aurora
  - Five colorful components reminiscent of the Aurora borealis.
  - Same usage for dark & bright ambiances.

---

## Nord Theme Colors Use Case Scenario & Recommendations

1. nord0 (`#1d212a` / `#2e3440`)
   - Role: origin color / Polar Night.
   - Dark ambiance:
     - Editor background and area coloring.
     - Not used for syntax tokens (would collide with background).
   - Bright ambiance:
     - Base text, editor caret, reserved syntax characters (curly/square brackets).
   - Rare: passive borders (can be used for higher visual distinction).

2. nord1
   - Brighter shade of nord0.
   - Dark ambiance:
     - Elevated UI elements: status bars, gutters, panels, modals, floating popups (notifications, autocomplete).
     - Interaction components: buttons, inputs, checkboxes.
     - Passive elements: borders, drop shadows.
   - Bright ambiance:
     - Subtle UI text; hover/active state animations.
   - Note: no official syntax highlighting port uses this currently.

3. nord2
   - Brighter variant of nord0.
   - Use:
     - Active editor line, selection, and text highlighting.
     - Alternative to nord1 for similar targets in both ambiances.

4. nord3
   - Brightest shade of nord0.
   - Dark ambiance:
     - Indent/wrap guide markers.
     - Comments and invisible/non-printable characters (syntax).
   - Bright ambiance:
     - Subtle/inconspicuous UI text (with nord1/nord2 darker variants).

5. nord4
   - Origin color of Snow Storm.
   - Dark ambiance:
     - UI elements like editor caret.
     - Syntax: variables, constants, attributes, fields.
   - Bright ambiance:
     - Elevated UI elements: status bars, gutters, panels, modals, popups, interaction components.
     - Passive uses: borders, drop shadows.
   - Note: not used for syntax highlighting in bright mode.

6. nord5
   - Brighter shade of nord4.
   - Dark ambiance:
     - Subtle UI text, hover/active transitions.
   - Bright ambiance:
     - Active editor line and selection highlighting.

7. nord6
   - Brightest Snow Storm shade.
   - Dark ambiance:
     - Elevated UI text requiring attention.
     - Syntax: plain text and reserved/structuring syntax characters (curly/square brackets).
   - Bright ambiance:
     - Background and area coloring (not used for syntax to avoid collisions).

8. nord7
   - Calm, high-contrast frozen polar water color.
   - Use:
     - UI elements that should stand out alongside primary accent `nord8`.
     - Syntax: classes, types, primitives.

9. nord8
   - Bright primary accent (pure ice).
   - Use:
     - Primary UI elements requiring highest attention.
     - Syntax: declarations, calls, function/method invocations.

10. nord9
    - Darker, less saturated arctic water tone.
    - Use:
      - Secondary UI elements needing visibility.
      - Syntax: language-specific keywords, support characters, operators, tags, punctuation.

11. nord10
    - Dark, intensive deep arctic ocean color.
    - Use:
      - Tertiary UI elements needing more attention than defaults.
      - Syntax: pragmas, comment keywords, preprocessor statements.

12. nord11
    - Error-state color.
    - Use:
      - UI: linter markers, Git diff deletions.
      - Syntax: override highlights for detected errors.

13. nord12
    - Rare / advanced-danger indicator.
    - Use:
      - UI: special or dangerous functionality.
      - Syntax: annotations, decorators.

14. nord13
    - Warning-state color.
    - Use:
      - UI: linter markers, Git diff modifications.
      - Syntax: escape characters, regex segments; override warning highlights.

15. nord14
    - Success-state color.
    - Use:
      - UI: success visualizations, Git diff additions.
      - Syntax: main color for strings (single/double/interpolated).

16. nord15
    - Rare / uncommon functionality indicator.
    - Use:
      - UI: uncommon features.
      - Syntax: numbers (integers, floats).

## Nord Theme Transparency Recommendation

- Tokens for transparency where needed (to match contrast or require transparency):

```
#______10,#______11,#______2e,#______3e,#______4e,#______5e,#______6e,#______7e,#______22,#______33,#______cc,#______d4,#______66,#______99,#______09
```

## Fixed Rule (Personal Implementation of Nord Theme for VSCODE)

- Foreground / Background mappings:
  1. Text/Foreground with background `#1d212a`, `#2e3440` = `#d8dee9`
  2. Text/Foreground with background `#3b4252`, `#434c5e` = `#e5e9f0`
  3. Text/Foreground with background `#88c0d0` = `#1d212a`
  4. Text/Foreground with background `#4c566a` = `#eceff4`
- Borders:
  5. General Border/Outline = `#4c566a`
  6. Colored Border/Outline = `#88c0d0`
- Cursor / Terminal:
  7. Terminal & Editor Cursor Caret Color foreground/background = `#2e3440` / `#d08770`
- Accent / Contrast:
  8. Accent/Main Color = Mainly `#88c0d0` (Frost)
  9. Contrast Ratio = Readability and long time coding
- Component backgrounds:
  10. StatusBar, MenuBar, SideBar, Panel, Terminal, ActivityBar (almost all major components except Editor) background/border = `#2e3440` / `#434c5e`
  11. Editor background = `#1d212a`
  12. Syntax highlighting = Must follow docs of Nord theme

## Theming Rule

- Minimalist, Nordic, Professional, Long-time use, Eye-Friendly, Aesthetic