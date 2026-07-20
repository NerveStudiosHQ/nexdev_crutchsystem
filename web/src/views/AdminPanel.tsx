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
          <span className="mr-auto flex items-center gap-2 text-[13px] text-zinc-400">
            <span className="inline-flex w-1.5 h-1.5 rounded-full bg-[#4ade80] animate-pulse" />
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
      <div className="flex items-center justify-between mb-3 px-1">
        <h2 className="text-[12px] font-semibold uppercase tracking-wider text-[#909296] flex items-center gap-2">
          <FiUsers className="w-3.5 h-3.5" />
          Forced Players
        </h2>
        <span className="text-[13px] font-semibold text-white tabular-nums bg-[#25262b] border border-[#373a40] rounded-ox-sm px-2.5 py-0.5">
          {count}
        </span>
      </div>

      <div className="max-h-[420px] overflow-y-auto -mx-1 px-1">
        {players.length === 0 ? (
          <motion.div
            initial={{ opacity: 0, y: 8 }} animate={{ opacity: 1, y: 0 }}
            className="py-14 flex flex-col items-center justify-center text-center"
          >
            <div className="w-16 h-16 rounded-full border border-[#373a40] bg-[#25262b] flex items-center justify-center mb-4">
              <FiUsers className="w-7 h-7 text-zinc-600" />
            </div>
            <p className="text-[15px] text-zinc-400 font-medium">No players are currently forced.</p>
            <p className="text-[13px] text-zinc-500 mt-1">Forced crutches will appear here in real time.</p>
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
                    className="ox-card flex items-center gap-3.5 px-3.5 py-2.5"
                  >
                    <span className="w-10 h-10 rounded-ox bg-[#141517] border border-[#2c2e33] flex items-center justify-center text-[13px] font-bold text-white tabular-nums shrink-0">
                      {p.id}
                    </span>

                    <div className="flex-1 min-w-0">
                      <div className="flex items-center gap-1.5 text-[14px] font-semibold text-white truncate">
                        <FiUser className="w-3.5 h-3.5 text-zinc-500 shrink-0" />
                        <span className="truncate">{p.name}</span>
                      </div>
                      <div className="text-[12px] text-zinc-400 mt-0.5 truncate">{p.sourceLabel ?? 'Unknown source'}</div>
                    </div>

                    <div
                      className={`flex items-center gap-1.5 text-[13px] font-semibold tabular-nums px-2.5 py-1 rounded-ox-sm border ${
                        warn
                          ? 'text-red-300 bg-red-500/10 border-red-500/30'
                          : 'text-white bg-[#141517] border-[#2c2e33]'
                      }`}
                    >
                      <FiClock className="w-3.5 h-3.5" />
                      {format(left)}
                    </div>

                    <Button
                      variant="danger"
                      className="!h-9 !px-3 !text-[13px]"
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
