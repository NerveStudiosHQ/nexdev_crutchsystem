type Props = { secondsLeft: number };

function format(seconds: number): string {
  const m = Math.floor(seconds / 60);
  const s = seconds % 60;
  return `${m}:${s.toString().padStart(2, '0')}`;
}

export default function PatientHUD({ secondsLeft }: Props) {
  return (
    <div className="absolute bottom-8 left-8 pointer-events-none">
      <div className="bg-black/70 backdrop-blur-md border border-white/15 rounded-lg shadow-panel min-w-[220px]">
        <div className="px-4 pt-3 pb-2 border-b border-white/10 flex items-center gap-3">
          <span className="inline-block w-2 h-2 rounded-full bg-white animate-pulse-bar" />
          <span className="text-[10px] uppercase tracking-[0.3em] text-white/60">
            Crutch Prescribed
          </span>
        </div>
        <div className="px-4 py-3 flex items-baseline justify-between gap-4">
          <span className="text-xs text-white/50">Auto-unequip in</span>
          <span className="font-display text-2xl tracking-wider tabular-nums">
            {format(secondsLeft)}
          </span>
        </div>
      </div>
    </div>
  );
}
