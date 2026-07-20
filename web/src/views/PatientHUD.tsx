import { useEffect, useState } from 'react';
import { motion } from 'framer-motion';
import { FiActivity } from 'react-icons/fi';
import type { HudPosition } from '../nui';
import { spring } from '../utils/motion';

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
  const warning = smoothed > 0 && smoothed <= WARN_THRESHOLD;

  // The fill + status dot theme with --ox-accent-rgb normally, then flip to the
  // shared danger hue when time is almost up.
  const fillColor = warning ? '#f87171' : 'rgb(var(--ox-accent-rgb))';

  return (
    <motion.div
      className={`absolute ${anchor} pointer-events-none`}
      initial={{ opacity: 0, scale: 0.9, y: 10 }}
      animate={{ opacity: 1, scale: 1, y: 0 }}
      exit={{ opacity: 0, scale: 0.94, y: 6, transition: { duration: 0.18, ease: 'easeIn' } }}
      transition={spring}
    >
      <div className="ox-panel min-w-[260px] overflow-hidden">
        {/* Header */}
        <div className="px-4 py-2.5 flex items-center gap-2.5 border-b border-[#2c2e33] bg-[#141517] rounded-t-[12px]">
          <span className="inline-block w-2 h-2 rounded-full shrink-0" style={{ background: fillColor }} />
          <span className="text-[13px] font-semibold text-white flex-1">Crutch Prescribed</span>
          <FiActivity className="w-3.5 h-3.5 text-zinc-500" />
        </div>

        {/* Countdown */}
        <div className="px-4 py-3 flex items-baseline justify-between gap-6">
          <span className="text-[13px] text-zinc-400">
            {warning ? 'Almost done' : 'Auto-unequip in'}
          </span>
          <span
            className="text-[26px] leading-none font-bold tabular-nums"
            style={{ color: fillColor }}
          >
            {format(Math.ceil(smoothed))}
          </span>
        </div>

        {/* Progress rail */}
        <div className="h-1.5 bg-[#141517]">
          <div
            className="h-full transition-[width] duration-200 ease-linear"
            style={{ width: `${fraction * 100}%`, background: fillColor }}
          />
        </div>
      </div>
    </motion.div>
  );
}
