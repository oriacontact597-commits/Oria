import { useState, type FormEvent, type ReactNode } from 'react'
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { AlertCircle, BookOpenCheck, Building2, GraduationCap, Plus, X } from 'lucide-react'
import api from '@/api/client'

type Partenariat = { establishmentId: string; establishmentName: string | null }
type Eleve = { trackingId: string; prenom: string; nom: string; niveau: string | null }
type Grade = { subject: string; grade: string; classAverage: string; rankInClass: string; appreciation: string }

const MATIERES = ['Mathématiques', 'Français', 'Anglais', 'Physique-Chimie', 'SVT', 'Histoire-Géographie']
const ANNEE = new Date().getFullYear()
const ANNEES = Array.from({ length: 4 }, (_, index) => `${ANNEE - index}-${ANNEE - index + 1}`)

export default function SchoolDashboard() {
  const client = useQueryClient()
  const [annee, setAnnee] = useState(ANNEES[0])
  const [trimestre, setTrimestre] = useState(1)
  const [eleveChoisi, setEleveChoisi] = useState<Eleve | null>(null)
  const [grades, setGrades] = useState<Grade[]>(MATIERES.map((subject) => ({
    subject, grade: '', classAverage: '', rankInClass: '', appreciation: '',
  })))
  const [erreur, setErreur] = useState('')

  const partenariat = useQuery({
    queryKey: ['school-partnership'],
    queryFn: async () => (await api.get<Partenariat>('/school/partenariat')).data,
  })
  const eleves = useQuery({
    queryKey: ['school-roster', annee],
    queryFn: async () => (await api.get<Eleve[]>('/school/eleves', { params: { academicYear: annee } })).data,
  })
  const envoyer = useMutation({
    mutationFn: async () => {
      if (!eleveChoisi) throw new Error('Choisissez un élève inscrit.')
      const bulletin = grades.filter((row) => row.grade !== '').map((row) => ({
        subject: row.subject.trim(),
        grade: Number(row.grade),
        classAverage: row.classAverage === '' ? null : Number(row.classAverage),
        rankInClass: row.rankInClass === '' ? null : Number(row.rankInClass),
        appreciation: row.appreciation.trim() || null,
      }))
      if (!bulletin.length) throw new Error('Saisissez au moins une note.')
      return api.post('/school/bulletins', {
        studentId: eleveChoisi.trackingId,
        academicYear: annee,
        trimester: trimestre,
        grades: bulletin,
      })
    },
    onSuccess: () => {
      setErreur('')
      setEleveChoisi(null)
      setGrades(MATIERES.map((subject) => ({ subject, grade: '', classAverage: '', rankInClass: '', appreciation: '' })))
      void client.invalidateQueries({ queryKey: ['school-roster', annee] })
    },
    onError: (error: unknown) => {
      const err = error as { response?: { data?: { message?: string } }; message?: string }
      setErreur(err.response?.data?.message || err.message || 'La transmission du bulletin a échoué.')
    },
  })

  function modifierNote(index: number, champ: keyof Grade, valeur: string) {
    setGrades((current) => current.map((row, rowIndex) => rowIndex === index ? { ...row, [champ]: valeur } : row))
  }

  function soumettre(event: FormEvent) {
    event.preventDefault()
    if (!eleveChoisi) return
    const confirme = window.confirm(`Confirmer l’envoi du bulletin de ${eleveChoisi.prenom} ${eleveChoisi.nom}, ${eleveChoisi.niveau || 'niveau non renseigné'}, ${annee}, trimestre ${trimestre} ?`)
    if (confirme) envoyer.mutate()
  }

  return (
    <div className="mx-auto max-w-6xl space-y-6">
      <div className="flex flex-wrap items-start justify-between gap-4">
        <div>
          <p className="text-sm font-semibold uppercase tracking-wide text-primary">Espace établissement</p>
          <h1 className="mt-1 text-2xl font-bold text-text-main">Gestion des bulletins</h1>
          <p className="mt-1 text-sm text-text-secondary">Transmettez les notes uniquement pour les élèves inscrits dans votre établissement.</p>
        </div>
        <label className="flex items-center gap-2 text-sm font-medium text-text-main">
          Année scolaire
          <select value={annee} onChange={(event) => setAnnee(event.target.value)} className="rounded-lg border border-border bg-white px-3 py-2">
            {ANNEES.map((value) => <option key={value}>{value}</option>)}
          </select>
        </label>
      </div>

      {partenariat.isError && <Notice text="Impossible de vérifier le rattachement de cet établissement." />}
      {partenariat.data && (
        <div className="flex items-center gap-4 rounded-2xl border border-border bg-white p-5 shadow-sm">
          <div className="rounded-xl bg-primary/10 p-3 text-primary"><Building2 className="h-6 w-6" /></div>
          <div>
            <p className="text-sm text-text-secondary">Compte rattaché à</p>
            <p className="font-semibold text-text-main">{partenariat.data.establishmentName || 'Établissement partenaire'}</p>
          </div>
        </div>
      )}

      <div className="grid gap-4 sm:grid-cols-2">
        <Stat icon={<GraduationCap className="h-5 w-5" />} label="Élèves rattachés" value={eleves.data?.length ?? (eleves.isPending ? '…' : '—')} />
        <Stat icon={<BookOpenCheck className="h-5 w-5" />} label="Période sélectionnée" value={`${annee} · T${trimestre}`} />
      </div>

      <section className="overflow-hidden rounded-2xl border border-border bg-white shadow-sm">
        <div className="flex flex-wrap items-center justify-between gap-3 border-b border-border px-5 py-4">
          <div>
            <h2 className="font-semibold text-text-main">Mes élèves inscrits</h2>
            <p className="text-sm text-text-secondary">La liste est limitée à votre établissement et à l’année sélectionnée.</p>
          </div>
          <label className="text-sm text-text-secondary">
            Trimestre&nbsp;
            <select value={trimestre} onChange={(event) => setTrimestre(Number(event.target.value))} className="rounded-lg border border-border bg-white px-2 py-1.5 text-text-main">
              {[1, 2, 3].map((value) => <option key={value} value={value}>T{value}</option>)}
            </select>
          </label>
        </div>
        {eleves.isPending ? <div className="p-8 text-center text-sm text-text-secondary">Chargement des inscriptions…</div>
          : eleves.isError ? <Notice text="La liste des élèves n’a pas pu être chargée. Actualisez la page ou contactez ORIA." />
            : !eleves.data?.length ? (
              <div className="p-10 text-center">
                <GraduationCap className="mx-auto h-9 w-9 text-primary/60" />
                <p className="mt-3 font-medium text-text-main">Aucun élève rattaché pour {annee}</p>
                <p className="mt-1 text-sm text-text-secondary">L’administration ORIA doit confirmer les inscriptions avant que vous puissiez transmettre des notes.</p>
              </div>
            ) : (
              <div className="overflow-x-auto">
                <table className="w-full text-left text-sm">
                  <thead className="bg-background text-xs uppercase text-text-secondary"><tr><th className="px-5 py-3">Élève</th><th className="px-5 py-3">Niveau</th><th className="px-5 py-3">Référence</th><th className="px-5 py-3">Action</th></tr></thead>
                  <tbody className="divide-y divide-border">
                    {eleves.data.map((eleve) => <tr key={eleve.trackingId}>
                      <td className="px-5 py-3 font-medium text-text-main">{eleve.prenom} {eleve.nom}</td>
                      <td className="px-5 py-3 text-text-secondary">{eleve.niveau || '—'}</td>
                      <td className="px-5 py-3 font-mono text-xs text-text-secondary">…{eleve.trackingId.slice(-6).toUpperCase()}</td>
                      <td className="px-5 py-3"><button onClick={() => { setErreur(''); setEleveChoisi(eleve) }} className="inline-flex items-center gap-1 rounded-lg bg-primary px-3 py-2 font-medium text-white hover:opacity-90"><Plus className="h-4 w-4" /> Saisir le bulletin</button></td>
                    </tr>)}
                  </tbody>
                </table>
              </div>
            )}
      </section>

      {eleveChoisi && <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/40 p-4" role="presentation">
        <form onSubmit={soumettre} className="max-h-[90vh] w-full max-w-3xl overflow-y-auto rounded-2xl bg-white p-6 shadow-xl" aria-label="Saisie du bulletin">
          <div className="flex items-start justify-between gap-4">
            <div><p className="text-sm text-text-secondary">Bulletin destiné à</p><h2 className="text-xl font-bold text-text-main">{eleveChoisi.prenom} {eleveChoisi.nom}</h2><p className="text-sm text-text-secondary">{eleveChoisi.niveau || 'Niveau non renseigné'} · {annee}</p></div>
            <button type="button" aria-label="Fermer" onClick={() => setEleveChoisi(null)} className="rounded-lg p-2 text-text-secondary hover:bg-background"><X className="h-5 w-5" /></button>
          </div>
          {erreur && <Notice text={erreur} />}
          <div className="mt-5 space-y-3">
            {grades.map((row, index) => <div key={index} className="grid grid-cols-1 gap-2 rounded-xl border border-border p-3 sm:grid-cols-4">
              <label className="sm:col-span-2"><span className="mb-1 block text-xs text-text-secondary">Matière</span><input required value={row.subject} onChange={(event) => modifierNote(index, 'subject', event.target.value)} className="w-full rounded-lg border border-border px-3 py-2" /></label>
              <label><span className="mb-1 block text-xs text-text-secondary">Note / 20</span><input required type="number" min="0" max="20" step="0.25" value={row.grade} onChange={(event) => modifierNote(index, 'grade', event.target.value)} className="w-full rounded-lg border border-border px-3 py-2" /></label>
              <label><span className="mb-1 block text-xs text-text-secondary">Moyenne classe</span><input type="number" min="0" max="20" step="0.25" value={row.classAverage} onChange={(event) => modifierNote(index, 'classAverage', event.target.value)} className="w-full rounded-lg border border-border px-3 py-2" /></label>
            </div>)}
          </div>
          <div className="mt-5 flex justify-end gap-3"><button type="button" onClick={() => setEleveChoisi(null)} className="rounded-lg border border-border px-4 py-2 text-text-main">Annuler</button><button disabled={envoyer.isPending} className="rounded-lg bg-primary px-4 py-2 font-semibold text-white disabled:opacity-60">{envoyer.isPending ? 'Transmission…' : 'Vérifier et transmettre'}</button></div>
        </form>
      </div>}
    </div>
  )
}

function Stat({ icon, label, value }: { icon: ReactNode; label: string; value: string | number }) {
  return <div className="flex items-center gap-4 rounded-2xl border border-border bg-white p-5 shadow-sm"><div className="rounded-xl bg-primary/10 p-3 text-primary">{icon}</div><div><p className="text-sm text-text-secondary">{label}</p><p className="text-xl font-bold text-text-main">{value}</p></div></div>
}

function Notice({ text }: { text: string }) {
  return <div role="alert" className="flex items-start gap-2 p-4 text-sm text-amber-800"><AlertCircle className="mt-0.5 h-4 w-4 shrink-0" />{text}</div>
}
