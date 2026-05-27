import { useEffect, useState } from 'react';
import type { HudPosition } from '../nui';

type Props = { secondsLeft: number; secondsTotal: number; position?: HudPosition };

const POSITION_CLASSES: Record<HudPosition, string> = {
  'top':          'top-8 left-1/2 -translate-x-1/2',
  'bottom':       'bottom-8 left-1/2 -translate-x-1/2',
  'left':         'left-8 top-1/2 -translate-y-1/2',
  'right':        'right-8 top-1/2 -translate-y-1/2',
  'top-left':     'top-8 left-8',
  'top-right':    'top-8 right-8',
  'bottom-left':  'bottom-8 left-8',
  'bottom-right': 'bottom-8 right-8',
};

function format(seconds: number): string {
  const m = Math.floor(seconds / 60);
  const s = seconds % 60;
  return `${m}:${s.toString().padStart(2, '0')}`;
}

const WARN_THRESHOLD = 15; // seconds

// Sub-second smoothing: server pushes once a second, but we tween the visible
// number between updates so the bar drains continuously instead of stepping.
export default function PatientHUD({ secondsLeft, secondsTotal, position = 'bottom-left' }: Props) {
  const anchor = POSITION_CLASSES[position] ?? POSITION_CLASSES['bottom-left'];
  const [smoothed, setSmoothed] = useState(secondsLeft);

  useEffect(() => {
    setSmoothed(secondsLeft);
    if (secondsLeft <= 0) return;
    const start = performance.now();
    const startSecs = secondsLeft;
    let raf = 0;
    const tick = (t: number) => {
      const elapsed = (t - start) / 1000;
      const next = Math.max(0, startSecs - elapsed);
      setSmoothed(next);
      if (next > 0) raf = requestAnimationFrame(tick);
    };
    raf = requestAnimationFrame(tick);
    return () => cancelAnimationFrame(raf);
  }, [secondsLeft]);

  const total = Math.max(secondsTotal, 1);
  const fraction = Math.max(0, Math.min(1, smoothed / total));
  const warning  = smoothed > 0 && smoothed <= WARN_THRESHOLD;

  return (
    <div className={`absolute ${anchor} pointer-events-none animate-fade-in`}>
      <div
        className={[
          'relative min-w-[240px] rounded-xl overflow-hidden',
          'bg-ink-50',
          'border border-white/15 shadow-panel',
          warning ? 'animate-pulse-bar' : '',
        ].join(' ')}
      >
        {/* Header */}
        <div className="px-4 pt-3 pb-2 border-b border-white/10 flex items-center gap-3">
          <span
            className={[
              'inline-block w-2 h-2 rounded-full',
              warning ? 'bg-white shadow-[0_0_8px_rgba(255,255,255,0.9)]' : 'bg-white/80',
              'animate-pulse-bar',
            ].join(' ')}
          />
          <span className="text-[10px] uppercase tracking-[0.3em] text-white/60">
            Crutch Prescribed
          </span>
        </div>

        {/* Countdown */}
        <div className="px-4 py-3 flex items-baseline justify-between gap-4">
          <span className="text-xs text-white/50">
            {warning ? 'Almost done' : 'Auto-unequip in'}
          </span>
          <span className="font-display text-2xl tracking-wider tabular-nums text-white">
            {format(Math.ceil(smoothed))}
          </span>
        </div>

        {/* Progress rail */}
        <div className="h-1 bg-white/10">
          <div
            className={[
              'h-full transition-[width] duration-200 ease-linear',
              warning
                ? 'bg-white shadow-[0_0_10px_rgba(255,255,255,0.7)]'
                : 'bg-white/80',
            ].join(' ')}
            style={{ width: `${fraction * 100}%` }}
          />
        </div>
      </div>
    </div>
  );
}
