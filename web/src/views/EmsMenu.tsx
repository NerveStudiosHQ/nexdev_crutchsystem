import { motion } from 'framer-motion';
import { FiPlusCircle, FiMinusCircle, FiChevronRight, FiActivity } from 'react-icons/fi';
import type { IconType } from 'react-icons';
import { fetchNui } from '../nui';
import Panel from '../components/Panel';
import Button from '../components/Button';
import { fadeUp, spring, staggerContainer } from '../utils/motion';

type Props = { title: string; targetId: number };

export default function EmsMenu({ title, targetId }: Props) {
  return (
    <Panel
      title={title}
      icon={<FiActivity />}
      subtitle={`Patient · ID ${targetId}`}
      width="w-[460px]"
      footer={
        <Button variant="ghost" onClick={() => fetchNui('ems:cancel')}>
          Close
        </Button>
      }
    >
      <motion.div variants={staggerContainer(0.07, 0.05)} initial="hidden" animate="show" className="grid grid-cols-1 gap-2.5">
        <Action
          icon={FiPlusCircle}
          label="Give Crutch"
          hint="Prescribe a crutch from your inventory. The patient is auto-forced for the configured duration."
          onClick={() => fetchNui('ems:give')}
        />
        <Action
          icon={FiMinusCircle}
          label="Remove Crutch"
          hint="Clear the patient's forced crutch and unequip it immediately."
          onClick={() => fetchNui('ems:remove')}
        />
      </motion.div>
    </Panel>
  );
}

function Action({ icon: Icon, label, hint, onClick }: { icon: IconType; label: string; hint: string; onClick: () => void }) {
  return (
    <motion.button
      variants={fadeUp}
      whileHover={{ y: -2 }}
      whileTap={{ scale: 0.985 }}
      transition={spring}
      onClick={onClick}
      className="group nex-card-interactive text-left px-4 py-3.5 flex items-center gap-3.5"
    >
      <span className="w-10 h-10 rounded-nex flex items-center justify-center shrink-0 border border-nex-border bg-white/[0.04] text-nex-muted group-hover:text-nex-bright group-hover:border-nex-border-light transition-colors text-lg">
        <Icon />
      </span>
      <span className="flex-1 min-w-0">
        <span className="block text-[14px] font-semibold text-nex-text group-hover:text-nex-bright transition-colors">{label}</span>
        <span className="block text-[11.5px] text-nex-muted mt-0.5 leading-relaxed">{hint}</span>
      </span>
      <FiChevronRight className="w-4 h-4 text-nex-dim opacity-0 -translate-x-1 group-hover:opacity-100 group-hover:translate-x-0 transition-all shrink-0" />
    </motion.button>
  );
}
