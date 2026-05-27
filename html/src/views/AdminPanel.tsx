import { useEffect, useState } from 'react';
import { fetchNui, type ForcedPlayer } from '../nui';
import Panel from '../components/Panel';
import Button from '../components/Button';

type Props = {
  title: string;
  players: ForcedPlayer[];
  setPlayers: (players: ForcedPlayer[]) => void;
};

function format(seconds: number): string {
  const m = Math.floor(seconds / 60);
  const s = seconds % 60;
  return `${m}:${s.toString().padStart(2, '0')}`;
}

export default function AdminPanel({ title, players, setPlayers }: Props) {
  const [refreshing, setRefreshing] = useState(false);

  const refresh = async () => {
    setRefreshing(true);
    const res = await fetchNui<{ ok: boolean; data: { allowed: boolean; players: ForcedPlayer[] } }>(
      'admin:refresh',
    );
    setRefreshing(false);
    if (res?.data?.allowed) setPlayers(res.data.players ?? []);
  };

  useEffect(() => {
    const t = setInterval(refresh, 5000);
    return () => clearInterval(t);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  return (
    <Panel
      title={title}
      subtitle="Live view of every player currently force-crutched."
      width="w-[640px]"
      footer={
        <>
          <Button variant="ghost" onClick={refresh} disabled={refreshing}>
            {refreshing ? 'Refreshing…' : 'Refresh'}
          </Button>
          <Button variant="primary" onClick={() => fetchNui('admin:close')}>
            Close
          </Button>
        </>
      }
    >
      <div className="max-h-[420px] overflow-y-auto -mx-2 px-2">
        {players.length === 0 ? (
          <div className="py-12 text-center text-white/40 text-sm">
            No players are currently forced.
          </div>
        ) : (
          <table className="w-full text-sm">
            <thead className="text-[10px] uppercase tracking-[0.2em] text-white/40">
              <tr className="border-b border-white/10">
                <th className="text-left py-2 px-2">ID</th>
                <th className="text-left py-2 px-2">Name</th>
                <th className="text-left py-2 px-2">Source</th>
                <th className="text-left py-2 px-2 tabular-nums">Time Left</th>
                <th className="text-right py-2 px-2"></th>
              </tr>
            </thead>
            <tbody>
              {players.map((p) => (
                <tr key={p.id} className="border-b border-white/5 hover:bg-white/5">
                  <td className="py-2 px-2 font-mono">{p.id}</td>
                  <td className="py-2 px-2 truncate max-w-[180px]">{p.name}</td>
                  <td className="py-2 px-2 text-white/60">{p.sourceLabel ?? '—'}</td>
                  <td className="py-2 px-2 font-mono tabular-nums">{format(p.secondsLeft)}</td>
                  <td className="py-2 px-2 text-right">
                    <Button
                      variant="danger"
                      onClick={async () => {
                        await fetchNui('admin:remove', { id: p.id });
                        setPlayers(players.filter((x) => x.id !== p.id));
                      }}
                    >
                      Remove
                    </Button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        )}
      </div>
    </Panel>
  );
}
