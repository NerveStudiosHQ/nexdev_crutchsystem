import { fetchNui } from '../nui';
import Panel from '../components/Panel';
import Button from '../components/Button';

type Props = {
  title: string;
  info: { price: number; chargeMoney: boolean; account: string; duration: number };
};

export default function MedicDialog({ title, info }: Props) {
  const price = info.chargeMoney ? info.price : 0;

  return (
    <Panel
      title={title}
      subtitle="Sit still while we remove your crutch."
      footer={
        <>
          <Button variant="ghost" onClick={() => fetchNui('medic:cancel')}>
            Cancel
          </Button>
          <Button variant="primary" onClick={() => fetchNui('medic:confirm')}>
            {price > 0 ? `Pay $${price.toLocaleString()}` : 'Remove Crutch'}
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
    <div className="bg-black/40 border border-white/10 rounded-md px-3 py-2">
      <div className="text-[10px] uppercase tracking-[0.2em] text-white/40">{label}</div>
      <div className={emphasis ? 'font-display text-lg mt-1' : 'text-sm mt-1'}>{value}</div>
    </div>
  );
}
