import { useState } from 'react'
import { useMutation, useQuery } from '@tanstack/react-query'
import api from '@/api/client'

type Releve = { trackingId: string; nomFichier: string; typeDocument: string }

export default function VerificationBac({ eleveId }: { eleveId: string }) {
  const [releveLu, setReleveLu] = useState<string>()
  const [error, setError] = useState('')
  const base = `/eleves/${eleveId}/suivi`
  const suivi = useQuery({
    queryKey: ['suivi-lycee', eleveId],
    queryFn: async () => (await api.get<{ bacConfirmeLe: string | null }>(base)).data,
  })
  const documents = useQuery({
    queryKey: ['releves-bac', eleveId],
    queryFn: async () => (await api.get<{ content: Releve[] }>(
      `/eleves/${eleveId}/documents`, { params: { size: 100 } },
    )).data.content.filter(document => document.typeDocument === 'RELEVE_NOTES'),
  })
  const confirmation = useMutation({
    mutationFn: (documentId: string) => api.post(`${base}/bac`, { documentId }),
    onSuccess: () => { setError(''); void suivi.refetch() },
    onError: () => setError('La confirmation du bac a échoué. Réessayez.'),
  })

  async function telecharger(document: Releve) {
    setError('')
    try {
      const response = await api.get<Blob>(`${base}/bac/releves/${document.trackingId}`, { responseType: 'blob' })
      const url = URL.createObjectURL(response.data)
      const link = window.document.createElement('a')
      link.href = url
      link.download = document.nomFichier
      link.click()
      window.setTimeout(() => URL.revokeObjectURL(url), 1000)
      setReleveLu(document.trackingId)
    } catch {
      setError('Le téléchargement du relevé a échoué.')
    }
  }

  return (
    <section className="border-t border-border pt-4 space-y-3">
      <h4 className="font-semibold">Vérification du bac</h4>
      {suivi.isPending || documents.isPending ? <p>Chargement des relevés…</p>
        : suivi.isError || documents.isError ? <p>Impossible de charger le dossier.</p>
        : suivi.data.bacConfirmeLe ? <p>Bac confirmé</p>
        : documents.data.length === 0 ? <p>Aucun relevé déposé.</p>
        : <>
            <p className="text-sm text-text-secondary">Vérifiez l’identité de l’élève, l’examen et la décision d’admission avant de confirmer.</p>
            <ul className="space-y-2">
              {documents.data.map(document => (
                <li key={document.trackingId} className="flex flex-wrap items-center gap-3">
                  <button className="text-primary underline" onClick={() => void telecharger(document)}>
                    Télécharger {document.nomFichier}
                  </button>
                  <button
                    className="rounded border border-border px-3 py-1 disabled:opacity-50"
                    disabled={releveLu !== document.trackingId || confirmation.isPending}
                    onClick={() => confirmation.mutate(document.trackingId)}
                  >
                    Confirmer l’admission
                  </button>
                </li>
              ))}
            </ul>
          </>}
      {error && <p role="alert" className="text-sm text-red-700">{error}</p>}
    </section>
  )
}
