import { useState } from 'react'
import { isAxiosError } from 'axios'
import { useMutation, useQuery } from '@tanstack/react-query'
import api from '@/api/client'

type Suivi = {
  niveau: string | null
  objectif: string | null
  joursActifs: number
  actions: { code: string; texte: string; terminee: boolean }[]
  moyennes: { annee: string; classe: string | null; valeur: number }[]
}

export default function SuiviEleve({ eleveId }: { eleveId: string }) {
  const [conseil, setConseil] = useState('')
  const path = `/eleves/${eleveId}/suivi`
  const suivi = useQuery({
    queryKey: ['suivi-lycee', eleveId],
    queryFn: async () => (await api.get<Suivi>(path)).data,
  })
  const envoyer = useMutation({
    mutationFn: () => api.put(`${path}/conseil`, { conseil: conseil.trim() }),
    onSuccess: () => { setConseil(''); void suivi.refetch() },
  })
  if (suivi.isPending) return <p>Chargement du suivi…</p>
  if (suivi.isError) return <p>{isAxiosError(suivi.error) && suivi.error.response?.status === 403
    ? 'L’élève doit partager son suivi avec vous depuis ORIA.'
    : 'Impossible de charger le suivi de cet élève.'}</p>

  return (
    <section className="space-y-3 border-t border-border pt-4">
      <h3 className="font-semibold">Suivi de l’élève</h3>
      <p>{suivi.data.niveau ?? 'Niveau à renseigner'} · {suivi.data.joursActifs} jour(s) avec une action terminée</p>
      {suivi.data.objectif && <p>Objectif · {suivi.data.objectif}</p>}
      {suivi.data.moyennes.length > 0 && <ul className="text-sm text-text-secondary">
        {suivi.data.moyennes.map((note, index) => <li key={index}>{note.classe ?? note.annee} · {note.valeur}/20</li>)}
      </ul>}
      <ul className="text-sm">
        {suivi.data.actions.map(action => (
          <li key={action.code}>{action.terminee ? 'Terminé' : 'À faire'} · {action.texte}</li>
        ))}
      </ul>
      <label className="block text-sm font-medium">
        Proposer une action pour aujourd’hui
        <textarea
          className="mt-1 w-full rounded border border-border p-2"
          value={conseil}
          maxLength={500}
          rows={2}
          onChange={event => setConseil(event.target.value)}
        />
      </label>
      <button
        className="rounded border border-primary px-3 py-1 text-primary disabled:opacity-50"
        disabled={!conseil.trim() || envoyer.isPending}
        onClick={() => envoyer.mutate()}
      >
        Enregistrer l’action
      </button>
      {envoyer.isError && <p role="alert">L’action n’a pas pu être enregistrée.</p>}
    </section>
  )
}
