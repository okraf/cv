# frozen_string_literal: true

require_relative 'cv-photo'

# Mise en page de la lettre : en-tête fin sur toute la largeur, coordonnées à gauche,
# `[.destinataire]` à droite, `[.objet]` souligné d'un filet, puis le texte en pleine largeur.
# Couleurs, tailles et polices : lm-photo-theme.yml.
class LmPhotoConverter < CvPhotoConverter
  register_for 'pdf'

  def convert_dlist node
    return super unless node.role? 'pictos'
    float do
      super
      @bas_contact = cursor
    end
  end

  def convert_paragraph node
    if node.role? 'destinataire'
      indent(t(:destinataire_gauche)) { ink_prose node.content, margin_bottom: 0 }
      move_cursor_to [cursor, @bas_contact || cursor].min
      move_down t(:objet_espace)
    elsif node.role? 'objet'
      ink_cv :objet, node.content
      ink_filet :objet
      move_down t(:objet_apres)
    else
      super
    end
    log :error, 'la lettre dépasse la page : raccourcir le texte' if page_number > 1 && !scratch?
  end

  private

  def ink_bandeau doc
    return if scratch?
    haut, left = t(:bandeau_hauteur), page_margin_left
    identite, metier = doc.doctitle.split ': ', 2
    metier, specialite = metier.split ' · ', 2
    canvas do
      fill_color, self.fill_color = self.fill_color, t(:fond_color)
      fill_rectangle [0, page_height], page_width, haut
      self.fill_color = fill_color
      ink_croisillons 0, haut, left + largeur_cv(:nom, identite)
      bounding_box [left, page_height - t(:nom_haut)], width: page_width - left, height: haut do
        indent(t(:nom_retrait)) { ink_cv :nom, identite }
        move_up t(:metier_resserrement)
        ink_cv :metier, %(<strong>#{metier}</strong>#{specialite ? " · #{specialite}" : ''})
      end
    end
    move_cursor_to page_height - haut - t(:haut) - bounds.absolute_bottom
  end
end
