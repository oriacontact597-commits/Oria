package tg.edtch.activEducation.profil.domain.entite;

import jakarta.persistence.Entity;
import jakarta.persistence.PrimaryKeyJoinColumn;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;
import lombok.experimental.SuperBuilder;

/** Compte de personnel scolaire séparé des comptes élèves, parents et administration. */
@Entity
@Table(name = "comptes_ecoles")
@PrimaryKeyJoinColumn(name = "id")
@Getter
@Setter
@NoArgsConstructor
@SuperBuilder
public class CompteEcole extends Utilisateur {
}
