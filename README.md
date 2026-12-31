
### CV with Asciidoctor (PDF)

Generate a clean, maintainable CV from an `*.adoc` file, then export it to **PDF** using **Asciidoctor**.

- Official website: [Asciidoctor](https://asciidoctor.org/)
- Based on (fork): [poznachowski/cv](https://github.com/poznachowski/cv)

#### Features

- CV written in **Asciidoc** (plain text, easy to version with Git)
- **PDF** export via `asciidoctor-pdf`
- Customizable theme and fonts (`themes/`, `fonts/`)

### Requirements

#### Linux

```bash
sudo apt update
sudo apt install ruby-asciidoctor-pdf
```

#### macOS

```bash
brew install asciidoctor
```

> Note: To generate a PDF you need `asciidoctor-pdf`.
> If `asciidoctor-pdf` is not available after installation, you can install it via RubyGems:
```bash
gem install asciidoctor-pdf
```

### Usage

#### Generate the PDFs

From the repository root:

```bash
asciidoctor-pdf -r ./themes/cv-photo.rb jpo.adoc     # CV
asciidoctor-pdf -r ./themes/lm-photo.rb jpo_lm.adoc  # cover letter
```

#### Customize for your own CV

- Text: `jpo.adoc` and `jpo_lm.adoc`. `[.lateral]` sections go to the black column, `[horizontal]` lists put the dates on the left
- Photo: `img/photo-profil.jpg`
- Icons: `img/pictos/`, with `[picto=name]` above a skill heading or a `[.pictos]` list (`name:: text`)
- Sizes, colours, fonts and spacing: `themes/cv-photo-theme.yml` (`themes/lm-photo-theme.yml` for the letter)

An error is reported when the text no longer fits on one page.

### Themes

| Theme | For | Command |
|---|---|---|
| `cv-photo` | CV with photo, black, white and gold | `asciidoctor-pdf -r ./themes/cv-photo.rb jpo.adoc` |
| `lm-photo` | matching cover letter | `asciidoctor-pdf -r ./themes/lm-photo.rb jpo_lm.adoc` |
| `cv` | classic CV, blue and red | `asciidoctor-pdf -a pdf-theme=cv -a pdf-themesdir=themes -a pdf-fontsdir=fonts _old/jpo.adoc` |
| `lm` | classic cover letter | `asciidoctor-pdf -a pdf-theme=lm -a pdf-themesdir=themes -a pdf-fontsdir=fonts _old/jpo_lm.adoc` |

The `.adoc` files are written for their own theme: start from `_old/` to use the classic ones.

### Project structure

- `jpo.adoc`, `jpo_lm.adoc`: CV and cover letter content
- `themes/`: Asciidoctor PDF themes, and page layouts for the photo ones (`.rb`)
- `fonts/`: fonts used by the themes
- `_old/`: previous CV and cover letter

### Copyright / Credits

This project is forked from: [poznachowski/cv](https://github.com/poznachowski/cv).  
Please refer to the original repository for licensing details, and keep the required attributions if you redistribute this project.
