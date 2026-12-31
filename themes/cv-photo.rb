# frozen_string_literal: true

require 'prawn-svg'

# Mise en page du CV « photo + colonne noire » pour Asciidoctor PDF.
# - titre du document : `= Prénom Nom: Métier · Spécialité`, dessiné dans le bandeau avec la photo (:photo:)
# - section `[.lateral]` : colonne noire de gauche ; les autres : à droite
# - liste `[horizontal]` : dates à gauche, puis « Poste + (saut de ligne) Lieu » et le détail
# - `[picto=nom]` sur une rubrique, ou liste `[.pictos]` (nom:: texte) : pictos de img/pictos/
# Couleurs, tailles et polices : cv-photo-theme.yml.
class CvPhotoConverter < (Asciidoctor::Converter.for 'pdf')
  register_for 'pdf'

  def ink_general_heading node, title, opts = {}
    return super unless opts[:role] == :doctitle
    ink_bandeau node.document
  end

  def convert_section sect, _opts = {}
    if sect.level > 1
      move_down 3 unless sect == sect.parent.blocks.first
      ink_rubrique sect
      return indent(axe_lateral) { traverse sect }
    end
    zone = (lateral = sect.role? 'lateral') ? :lateral : :corps
    left, width = lateral ? [t(:colonne_marge), t(:colonne_largeur) - t(:colonne_marge) * 2] :
      [t(:corps_gauche), page_width - t(:corps_gauche) - t(:corps_droite)]
    @curseurs ||= Hash.new page_height - t(:bandeau_hauteur) - t(:haut)
    sect.set_attr 'pdf-page-start', page_number
    sect.set_attr 'pdf-anchor', (anchor = derive_anchor_from_id sect.id, page_number.to_s)
    add_dest anchor, (dest_xyz 0, @curseurs[zone])
    page_debut = page_number
    align, @base_text_align = @base_text_align, (lateral ? (t(:lateral_text_align) || 'center') : 'left')
    bounding_box [left, @curseurs[zone]], width: width, height: @curseurs[zone] do
      ink_cv (lateral ? :lateral_section : :section), sect.title
      ink_filet lateral ? :lateral_section : :section
      move_down 5
      if lateral
        # les listes de pictos gèrent elles-mêmes l'axe du texte
        axe = sect.blocks.any? {|b| b.context == :paragraph } ? axe_lateral : 0
        indent(axe) { theme_font(:cv_lateral) { traverse sect } }
      else
        traverse sect
      end
      @curseurs[zone] = y - t(:section_espace)
    end
    @base_text_align = align
    return if scratch?
    log :info, %(#{sect.title} : reste #{@curseurs[zone].round} pt)
    log :error, %(« #{sect.title} » dépasse la page : raccourcir le texte) if page_number > page_debut
  end

  def convert_dlist node
    return ink_liste_pictos node if node.role? 'pictos'
    return super unless node.style == 'horizontal'
    node.items.each_with_index do |(terms, desc), idx|
      move_down t(:entree_espace) if idx > 0
      ink_etape idx
      float do
        move_down t(:dates_decalage) || 0
        ink_cv :dates, terms[0].text
      end
      indent t(:dates_largeur) do
        poste, lieu = desc.text.split %r/<br\s*\/?>\s*/, 2
        ink_cv :poste, poste
        ink_cv :lieu, lieu, margin_bottom: (desc.blocks? ? 1.5 : 0) if lieu
        traverse desc if desc.blocks?
      end
    end
  end

  private

  def t key
    @theme[%(cv_#{key})]
  end

  def ink_cv category, text, opts = {}
    theme_font %(cv_#{category}).to_sym do
      character_spacing t(%(#{category}_letter_spacing)) || 0 do
        ink_prose text, { margin_bottom: 0 }.merge(opts)
      end
    end
  end

  # Picto et titre de rubrique, centrés ensemble.
  def ink_rubrique sect
    return ink_cv :lateral_rubrique, sect.title, margin_bottom: 1 unless (nom = sect.attr 'picto')
    taille, ecart = t(:picto_taille), 4
    move_down t(:picto_espace)
    largeur = largeur_cv :lateral_rubrique, sect.title
    gauche = (bounds.width - largeur - taille - ecart) / 2
    gauche, ecart = 0, axe_lateral - taille if axe_lateral > 0
    ink_ligne_picto sect.document, nom, gauche, :lateral_rubrique, sect.title, ecart
  end

  # Pictos alignés en colonne, textes à droite, le tout centré dans la colonne.
  def ink_liste_pictos node
    lignes = node.items.map {|(terms, desc)| [terms[0].text, desc.text] }
    taille, ecart = t(:picto_taille), 7
    gauche = (bounds.width - lignes.map {|_, texte| largeur_cv :lateral, texte }.max - taille - ecart) / 2
    gauche, ecart = 0, axe_lateral - taille if axe_lateral > 0
    lignes.each_with_index do |(nom, texte), idx|
      move_down t(:picto_ligne) if idx > 0
      ink_ligne_picto node.document, nom, gauche, :lateral, texte, ecart
    end
  end

  # Une ligne : picto, puis texte centré sur sa hauteur.
  def ink_ligne_picto doc, nom, gauche, category, texte, ecart
    taille, haut = t(:picto_taille), cursor
    trait = (File.read doc.normalize_system_path %(img/pictos/#{nom}.svg))
      .gsub('#EFEEEC', %(##{t :picto_color})).gsub('#E2BD3C', %(##{t :picto_detail_color}))
    float { svg trait, at: [gauche, haut], width: taille, height: taille } unless scratch?
    float do
      move_down t(:picto_texte_decalage)
      indent(gauche + taille + ecart) { ink_cv category, texte, align: :left }
    end
    move_down taille
  end

  def largeur_cv category, texte
    theme_font %(cv_#{category}).to_sym do
      texte = transform_text texte, @text_transform if @text_transform
      gras = font_styles.include? :bold
      espace = t(%(#{category}_letter_spacing)) || 0
      (width_of (gras ? %(<strong>#{texte}</strong>) : texte), inline_format: true) + (texte.gsub(/<[^>]+>/, '').length * espace)
    end
  end

  def ink_bandeau doc
    return if scratch?
    haut, colonne = t(:bandeau_hauteur), t(:colonne_largeur)
    fill_color, self.fill_color = self.fill_color, t(:fond_color)
    fill_rectangle [0, page_height], page_width, haut
    fill_rectangle [0, page_height], colonne, page_height
    self.fill_color = fill_color
    ink_photo (doc.normalize_system_path doc.attr 'photo'), colonne, haut
    identite, metier = doc.doctitle.split ': ', 2
    metier, specialite = metier.split ' · ', 2
    left = t :corps_gauche
    ink_croisillons colonne, haut, left + t(:nom_retrait) + largeur_cv(:nom, identite)
    bounding_box [left, page_height - t(:nom_haut)], width: page_width - left - 15, height: page_height - t(:nom_haut) do
      indent(t(:nom_retrait) || 0) { ink_cv :nom, identite }
      move_up t(:metier_resserrement) || 0
      ink_cv :metier, metier
      ink_cv :specialite, specialite if specialite
    end
  end

  # Filet sous un titre de section, si le thème donne `<titre>_filet_color`.
  def ink_filet category
    return unless (color = t %(#{category}_filet_color))
    move_down t(:filet_ecart) || 2
    stroke_horizontal_rule color, line_width: 1
  end

  # Axe commun des textes de la colonne, à droite des pictos (0 : textes centrés).
  def axe_lateral
    t(:lateral_axe) || 0
  end

  # Croix de repérage venant de la droite du bandeau, jusque sous le texte ; le fondu s'éteint
  # après `croisillon_etendue` (part de la largeur du bandeau).
  def ink_croisillons colonne, haut, fin_nom
    return unless (couleur = t :croisillon_color)
    pas, bras, debut = t(:croisillon_pas), 2.2, page_width - (page_width - colonne) * t(:croisillon_etendue)
    # hauteur des lettres du nom : les croix qui tombent dedans disparaissent, sans bout qui dépasse
    haut_nom, corps = page_height - t(:nom_haut), t(:nom_font_size)
    lettres = [haut_nom - corps * 1.2, haut_nom - corps * 0.33]
    save_graphics_state do
      self.stroke_color = couleur
      self.line_width = 0.5
      ((page_width - debut) / pas).floor.times do |i|
        x = page_width - pas / 2.0 - i * pas
        transparent t(:croisillon_opacite) * ((x - debut) / (page_width - pas / 2.0 - debut)) do
          (haut / pas).round.times do |j|
            cy = page_height - pas / 2.0 - j * pas
            next if x - bras < fin_nom + 2 && cy.between?(*lettres)
            stroke_line [x - bras, cy], [x + bras, cy]
            stroke_line [x, cy - bras], [x, cy + bras]
          end
        end
      end
    end
  end

  # Ligne du parcours, d'une étape à la suivante, si le thème donne `piste_color` ;
  # point plein pour le poste le plus récent.
  def ink_etape idx
    return if scratch? || !t(:piste_color)
    @piste_y = nil if idx == 0 # une ligne par section
    x, rayon, centre = t(:piste_gauche), 2.7, y - t(:piste_etape_decalage)
    actif = idx == 0 && (@pistes_listes = (@pistes_listes || 0) + 1) == 2
    canvas do
      save_graphics_state do
        self.line_width = 1
        self.stroke_color = t :piste_color
        self.fill_color = t :piste_point_color
        stroke_line [x, @piste_y], [x, centre + rayon] if @piste_y
        actif ? (fill_circle [x, centre], rayon + 0.5) : (stroke_circle [x, centre], rayon)
      end
    end
    @piste_y = centre - rayon
  end

  # Photo calée en haut et recadrée pour remplir le cadre, jamais déformée.
  def ink_photo path, width, height
    _, info = build_image_object path
    ratio = [width.to_f / info.width, height.to_f / info.height].max
    w, h = info.width * ratio, info.height * ratio
    save_graphics_state do
      rectangle [0, page_height], width, height
      add_content 'W n'
      image path, at: [(width - w) / 2, page_height], width: w
    end
  end
end
