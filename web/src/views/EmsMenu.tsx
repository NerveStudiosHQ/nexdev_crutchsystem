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
      width="w-[480px]"
      footer={
        <Button variant="ghost" onClick={() => fetchNui('ems:cancel')}>
          Close
        </Button>
      }
    >
      <motion.div variants={staggerContainer(0.07, 0.05)} initial="hidden" animate="show" className="grid grid-cols-1 gap-3">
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
      whileTap={{ scale: 0.98 }}
      transition={spring}
      onClick={onClick}
      className="group ox-card ox-card-hover cursor-pointer text-left px-4 py-3.5 flex items-center gap-3.5"
    >
      <span className="w-11 h-11 rounded-ox flex items-center justify-center shrink-0 bg-[#141517] border border-[#2c2e33] text-zinc-300 group-hover:text-white transition-colors text-lg">
        <Icon />
      </span>
      <span className="flex-1 min-w-0">
        <span className="block text-[15px] font-semibold text-white">{label}</span>
        <span className="block text-[13px] text-zinc-400 mt-0.5 leading-relaxed">{hint}</span>
      </span>
      <FiChevronRight className="w-4 h-4 text-zinc-500 opacity-0 -translate-x-1 group-hover:opacity-100 group-hover:translate-x-0 transition-all shrink-0" />
    </motion.button>
  );
}
