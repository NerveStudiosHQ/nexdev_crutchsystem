import { useEffect, useRef, useState } from 'react';
import { AnimatePresence, motion } from 'framer-motion';
import { FiShield, FiUser, FiClock, FiRotateCw, FiTrash2, FiUsers } from 'react-icons/fi';
import { fetchNui, type ForcedPlayer } from '../nui';
import Panel from '../components/Panel';
import Button from '../components/Button';
import { fadeUp, spring, staggerContainer, useCountUp } from '../utils/motion';

type Props = {
  title: string;
  players: ForcedPlayer[];
  setPlayers: (players: ForcedPlayer[]) => void;
};

function format(seconds: number): string {
  const m = Math.floor(seconds / 60);
  const s = Math.floor(seconds % 60);
  return `${m}:${s.toString().padStart(2, '0')}`;
}

export default function AdminPanel({ title, players, setPlayers }: Props) {
  const [refreshing, setRefreshing] = useState(false);

  // The server pushes whole-second values every 5s; we tick locally each second
  // so the table drains live instead of jumping. `syncedAt` is the wall-clock of
  // the last server sync, reset whenever the players array identity changes.
  const syncedAt = useRef<number>(performance.now());
  const [, forceTick] = useState(0);

  useEffect(() => { syncedAt.current = performance.now(); }, [players]);
  useEffect(() => {
    const t = setInterval(() => forceTick((n) => n + 1), 1000);
    return () => clearInterval(t);
  }, []);

  const refresh = async () => {
    setRefreshing(true);
    const res = await fetchNui<{ ok: boolean; data: { allowed: boolean; players: ForcedPlayer[] } }>('admin:refresh');
    setRefreshing(false);
    if (res?.data?.allowed) setPlayers(res.data.players ?? []);
  };

  useEffect(() => {
    const t = setInterval(refresh, 5000);
    return () => clearInterval(t);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const elapsed = Math.floor((performance.now() - syncedAt.current) / 1000);
  const count = useCountUp(players.length, 500);

  return (
    <Panel
      title={title}
      icon={<FiShield />}
      width="w-[680px]"
      subtitle="Live view of every player currently force-crutched."
      onClose={() => fetchNui('admin:close')}
      footer={
        <>
          <span className="mr-auto flex items-center gap-2 text-[11.5px] text-nex-muted">
            <span className="inline-flex w-1.5 h-1.5 rounded-full bg-nex-success animate-glow-pulse" />
            Live · auto-refresh 5s
          </span>
          <Button variant="ghost" onClick={refresh} disabled={refreshing}>
            <FiRotateCw className={`w-3.5 h-3.5 ${refreshing ? 'animate-spin' : ''}`} />
            {refreshing ? 'Refreshing…' : 'Refresh'}
          </Button>
          <Button variant="primary" onClick={() => fetchNui('admin:close')}>
            Close
          </Button>
        </>
      }
    >
      {/* Count summary */}
      <div className="flex items-center justify-between mb-3">
        <h2 className="nex-section-header flex items-center gap-2">
          <FiUsers className="w-3.5 h-3.5" />
          Forced Players
        </h2>
        <span className="text-[11px] font-bold text-nex-bright tabular-nums bg-white/[0.06] border border-nex-border rounded-full px-2.5 py-0.5">
          {count}
        </span>
      </div>

      <div className="max-h-[420px] overflow-y-auto -mx-1 px-1">
        {players.length === 0 ? (
          <motion.div
            initial={{ opacity: 0, y: 8 }} animate={{ opacity: 1, y: 0 }}
            className="py-16 text-center"
          >
            <div className="mx-auto w-14 h-14 rounded-2xl bg-gradient-accent flex items-center justify-center text-accent-fg shadow-glow-accent mb-4 text-xl">
              <FiUsers />
            </div>
            <p className="text-[13px] text-nex-subtle font-medium">No players are currently forced.</p>
            <p className="text-[11.5px] text-nex-dim mt-1">Forced crutches will appear here in real time.</p>
          </motion.div>
        ) : (
          <motion.div variants={staggerContainer(0.04, 0.02)} initial="hidden" animate="show" className="space-y-2">
            <AnimatePresence initial={false}>
              {players.map((p) => {
                const left = Math.max(0, p.secondsLeft - elapsed);
                const warn = left > 0 && left <= 15;
                return (
                  <motion.div
                    key={p.id}
                    variants={fadeUp}
                    layout
                    exit={{ opacity: 0, x: 24, transition: { duration: 0.18 } }}
                    transition={spring}
                    className="nex-card flex items-center gap-3.5 px-3.5 py-2.5"
                  >
                    <span className="w-9 h-9 rounded-nex bg-white/[0.05] border border-nex-border flex items-center justify-center text-[12px] font-bold text-nex-bright tabular-nums shrink-0">
                      {p.id}
                    </span>

                    <div className="flex-1 min-w-0">
                      <div className="flex items-center gap-1.5 text-[13.5px] font-semibold text-nex-text truncate">
                        <FiUser className="w-3.5 h-3.5 text-nex-dim shrink-0" />
                        <span className="truncate">{p.name}</span>
                      </div>
                      <div className="text-[11px] text-nex-muted mt-0.5 truncate">{p.sourceLabel ?? 'Unknown source'}</div>
                    </div>

                    <div
                      className={`flex items-center gap-1.5 text-[13px] font-bold tabular-nums px-2.5 py-1 rounded-nex border ${
                        warn
                          ? 'text-nex-danger bg-nex-danger-dim border-nex-danger/30'
                          : 'text-nex-bright bg-white/[0.05] border-nex-border'
                      }`}
                    >
                      <FiClock className={`w-3.5 h-3.5 ${warn ? 'animate-glow-pulse' : ''}`} />
                      {format(left)}
                    </div>

                    <Button
                      variant="danger"
                      className="px-3 py-1.5"
                      onClick={async () => {
                        await fetchNui('admin:remove', { id: p.id });
                        setPlayers(players.filter((x) => x.id !== p.id));
                      }}
                    >
                      <FiTrash2 className="w-3.5 h-3.5" />
                      Remove
                    </Button>
                  </motion.div>
                );
              })}
            </AnimatePresence>
          </motion.div>
        )}
      </div>
    </Panel>
  );
}
