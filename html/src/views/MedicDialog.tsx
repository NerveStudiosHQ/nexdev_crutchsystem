import { useEffect, useRef, useState } from 'react';
import { fetchNui } from '../nui';
import Panel from '../components/Panel';
import Button from '../components/Button';

type Props = {
  title: string;
  info: { price: number; chargeMoney: boolean; account: string; duration: number };
};

type Phase = 'idle' | 'working' | 'done' | 'error';

export default function MedicDialog({ title, info }: Props) {
  const price = info.chargeMoney ? info.price : 0;
  const [phase, setPhase] = useState<Phase>('idle');
  const [progress, setProgress] = useState(0);
  const [errorMsg, setErrorMsg] = useState<string | null>(null);
  const rafRef = useRef<number | null>(null);

  // Animate the progress bar over the configured animation duration while
  // we're in the working phase. When it finishes, request completion.
  useEffect(() => {
    if (phase !== 'working') return;
    const start = performance.now();
    const tick = (t: number) => {
      const p = Math.min(1, (t - start) / Math.max(info.duration, 200));
      setProgress(p);
      if (p < 1) rafRef.current = requestAnimationFrame(tick);
      else setPhase('done');
    };
    rafRef.current = requestAnimationFrame(tick);
    return () => {
      if (rafRef.current !== null) cancelAnimationFrame(rafRef.current);
    };
  }, [phase, info.duration]);

  useEffect(() => {
    if (phase !== 'done') return;
    (async () => {
      const res = await fetchNui<{ ok: boolean; error?: string }>('medic:complete');
      if (!res?.ok) {
        setErrorMsg(res?.error ?? 'Removal failed.');
        setPhase('error');
      }
    })();
  }, [phase]);

  const onCancel = async () => {
    if (phase === 'working') {
      if (rafRef.current !== null) cancelAnimationFrame(rafRef.current);
      await fetchNui('medic:cancel');
      return;
    }
    await fetchNui('medic:cancel');
  };

  const onConfirm = async () => {
    setErrorMsg(null);
    const res = await fetchNui<{ ok: boolean; error?: string }>('medic:start');
    if (!res?.ok) {
      setErrorMsg(res?.error ?? 'Could not start.');
      setPhase('error');
      return;
    }
    setPhase('working');
  };

  return (
    <Panel
      title={title}
      subtitle={
        phase === 'working'
          ? 'Sit still — the medic is working on you.'
          : phase === 'error'
          ? 'Something went wrong.'
          : 'Sit still while we remove your crutch.'
      }
      footer={
        <>
          <Button variant="ghost" onClick={onCancel}>
            {phase === 'working' ? 'Stop' : 'Cancel'}
          </Button>
          <Button
            variant="primary"
            disabled={phase === 'working' || phase === 'done'}
            onClick={onConfirm}
          >
            {phase === 'working'
              ? 'Working…'
              : price > 0
              ? `Pay $${price.toLocaleString()}`
              : 'Remove Crutch'}
          </Button>
        </>
      }
    >
      <div className="space-y-4">
        <div className="grid grid-cols-2 gap-3">
          <Stat label="Service" value="Crutch removal" />
          <Stat label="Account" value={info.account === 'bank' ? 'Bank' : 'Cash'} />
          <Stat label="Duration" value={`${(info.duration / 1000).toFixed(1)}s`} />
          <Stat
            label="Price"
            value={price > 0 ? `$${price.toLocaleString()}` : 'Free'}
            emphasis
          />
        </div>

        {(phase === 'working' || phase === 'done') && (
          <ProgressBar value={progress} />
        )}

        {errorMsg && (
          <div className="text-sm text-white bg-white/10 border-l-2 border-white/60 px-3 py-2 rounded">
            {errorMsg}
          </div>
        )}

        <div className="text-xs text-white/50 leading-relaxed border-l-2 border-white/20 pl-3">
          You'll play a brief animation, then your crutch is removed. Cancelling
          mid-animation does not charge you.
        </div>
      </div>
    </Panel>
  );
}

function Stat({ label, value, emphasis }: { label: string; value: string; emphasis?: boolean }) {
  return (
    <div className="bg-black/40 border border-white/10 rounded-md px-3 py-2 transition-colors hover:border-white/20">
      <div className="text-[10px] uppercase tracking-[0.2em] text-white/40">{label}</div>
      <div className={emphasis ? 'font-display text-lg mt-1 tabular-nums' : 'text-sm mt-1'}>
        {value}
      </div>
    </div>
  );
}

function ProgressBar({ value }: { value: number }) {
  const pct = Math.round(value * 100);
  return (
    <div className="space-y-1">
      <div className="flex items-center justify-between text-[10px] uppercase tracking-[0.2em] text-white/40">
        <span>Removing crutch</span>
        <span className="tabular-nums">{pct}%</span>
      </div>
      <div className="h-1.5 bg-white/10 rounded-full overflow-hidden">
        <div
          className="h-full bg-white rounded-full transition-[width] duration-75 ease-linear shadow-[0_0_12px_rgba(255,255,255,0.45)]"
          style={{ width: `${pct}%` }}
        />
      </div>
    </div>
  );
}
