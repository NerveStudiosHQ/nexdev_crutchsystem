import { fetchNui } from '../nui';
import Panel from '../components/Panel';
import Button from '../components/Button';

type Props = { title: string; targetId: number };

export default function EmsMenu({ title, targetId }: Props) {
  return (
    <Panel
      title={title}
      subtitle={`Patient: ID ${targetId}`}
      footer={
        <Button variant="ghost" onClick={() => fetchNui('ems:cancel')}>
          Close
        </Button>
      }
    >
      <div className="grid grid-cols-1 gap-2">
        <Action
          label="Give Crutch"
          hint="Prescribe a crutch from your inventory. Patient will be auto-forced."
          onClick={() => fetchNui('ems:give')}
        />
        <Action
          label="Remove Crutch"
          hint="Clear the patient's forced crutch and unequip immediately."
          onClick={() => fetchNui('ems:remove')}
        />
      </div>
    </Panel>
  );
}

function Action({
  label,
  hint,
  onClick,
}: {
  label: string;
  hint: string;
  onClick: () => void;
}) {
  return (
    <button
      onClick={onClick}
      className="text-left bg-black/40 border border-white/10 hover:border-white/40 hover:bg-white/5 transition-colors rounded-lg px-4 py-3 group"
    >
      <div className="font-display tracking-wide text-base text-white group-hover:text-white">
        {label}
      </div>
      <div className="text-xs text-white/50 mt-1 leading-relaxed">{hint}</div>
    </button>
  );
}
