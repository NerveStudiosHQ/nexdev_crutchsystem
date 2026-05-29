import { useEffect, useRef, useState } from 'react';
import { motion } from 'framer-motion';
import { FiActivity, FiClock, FiCreditCard, FiDollarSign, FiTool, FiAlertTriangle } from 'react-icons/fi';
import { fetchNui } from '../nui';
import Panel from '../components/Panel';
import Button from '../components/Button';
import { fadeUp, staggerContainer, useCountUp } from '../utils/motion';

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
    if (phase === 'working' && rafRef.current !== null) cancelAnimationFrame(rafRef.current);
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
      icon={<FiActivity />}
      width="w-[460px]"
      bodyClassName="space-y-4"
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
            {phase === 'working' ? 'Working…' : price > 0 ? <PayLabel price={price} /> : 'Remove Crutch'}
          </Button>
        </>
      }
    >
      <motion.div variants={staggerContainer(0.06, 0.04)} initial="hidden" animate="show" className="grid grid-cols-2 gap-3">
        <Stat icon={<FiTool />} label="Service" value="Crutch removal" />
        <Stat icon={<FiCreditCard />} label="Account" value={info.account === 'bank' ? 'Bank' : 'Cash'} />
        <Stat icon={<FiClock />} label="Duration" value={`${(info.duration / 1000).toFixed(1)}s`} />
        <Stat
          icon={<FiDollarSign />}
          label="Price"
          value={price > 0 ? `$${price.toLocaleString()}` : 'Free'}
          emphasis
        />
      </motion.div>

      {(phase === 'working' || phase === 'done') && <ProgressBar value={progress} />}

      {errorMsg && (
        <motion.div
          initial={{ opacity: 0, y: -6 }} animate={{ opacity: 1, y: 0 }}
          className="flex items-start gap-2.5 text-[13px] text-nex-danger bg-nex-danger-dim border border-nex-danger/30 px-3.5 py-2.5 rounded-nex"
        >
          <FiAlertTriangle className="w-4 h-4 mt-0.5 shrink-0" />
          <span>{errorMsg}</span>
        </motion.div>
      )}

      <p className="text-[11.5px] text-nex-muted leading-relaxed border-l-2 border-nex-border-bright pl-3">
        You'll play a brief animation, then your crutch is removed. Cancelling
        mid-animation does not charge you.
      </p>
    </Panel>
  );
}

function PayLabel({ price }: { price: number }) {
  const n = useCountUp(price, 600);
  return <span className="tabular-nums">Pay ${n.toLocaleString()}</span>;
}

function Stat({ icon, label, value, emphasis }: { icon: React.ReactNode; label: string; value: string; emphasis?: boolean }) {
  return (
    <motion.div variants={fadeUp} className="nex-card px-3.5 py-3 transition-colors hover:border-nex-border-light">
      <div className="flex items-center gap-1.5 text-[11px] font-medium text-nex-muted">
        <span className="text-nex-bright/80">{icon}</span>
        {label}
      </div>
      <div className={`mt-1.5 tabular-nums ${emphasis ? 'text-lg font-bold text-nex-bright' : 'text-[13px] font-semibold text-nex-text'}`}>
        {value}
      </div>
    </motion.div>
  );
}

function ProgressBar({ value }: { value: number }) {
  const pct = Math.round(value * 100);
  return (
    <div className="space-y-1.5">
      <div className="flex items-center justify-between text-[11.5px] text-nex-muted">
        <span>Removing crutch</span>
        <span className="tabular-nums text-nex-subtle font-semibold">{pct}%</span>
      </div>
      <div className="h-2 rounded-full overflow-hidden bg-white/[0.08] border border-nex-border">
        <div
          className="nex-sheen relative h-full rounded-full transition-[width] duration-75 ease-linear"
          style={{
            width: `${pct}%`,
            background: 'linear-gradient(90deg, rgb(var(--nex-accent-rgb) / 0.85), rgb(var(--nex-accent-rgb)))',
            boxShadow: '0 0 14px -2px rgb(var(--nex-accent-rgb) / 0.7)',
          }}
        />
      </div>
    </div>
  );
}
