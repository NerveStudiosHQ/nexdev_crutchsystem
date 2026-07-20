import type { ReactNode } from 'react';
import { motion } from 'framer-motion';
import { FiX } from 'react-icons/fi';
import { spring } from '../utils/motion';

type Props = {
  title: string;
  subtitle?: string;
  /** Accent tile rendered to the left of the title (e.g. an icon). */
  icon?: ReactNode;
  children: ReactNode;
  footer?: ReactNode;
  width?: string;
  /** Extra classes for the body wrapper (e.g. spacing). */
  bodyClassName?: string;
  /** Renders a square close button in the header when provided. */
  onClose?: () => void;
};

// Solid raised panel (crafting-bench spec): #141517 header/footer bands over a
// #1a1b1e body, hairline #2c2e33 dividers, accent-filled icon tile. The
// enter/exit spring is owned by the parent (App wraps each view in
// panelVariants), so this stays a pure presentational shell.
export default function Panel({ title, subtitle, icon, children, footer, width = 'w-[460px]', bodyClassName = '', onClose }: Props) {
  return (
    <div className={`${width} ox-panel overflow-hidden flex flex-col`}>
      <header className="px-5 py-4 flex items-center gap-3.5 border-b border-[#2c2e33] bg-[#141517] rounded-t-[12px] shrink-0">
        {icon && (
          <div className="w-12 h-12 rounded-ox bg-[#25262b] border border-[#373a40] flex items-center justify-center text-white shrink-0 text-lg">
            {icon}
          </div>
        )}
        <div className="flex-1 min-w-0">
          <h1 className="text-[19px] font-bold text-white leading-tight truncate">{title}</h1>
          {subtitle && <p className="text-[13px] text-zinc-400 mt-0.5 font-medium">{subtitle}</p>}
        </div>
        {onClose && (
          <motion.button
            whileTap={{ scale: 0.9 }}
            transition={spring}
            onClick={onClose}
            title="Close (Esc)"
            className="w-11 h-11 rounded-ox border border-[#373a40] bg-[#25262b] hover:bg-[#2c2e33] hover:border-[#5c5f66] flex items-center justify-center text-zinc-300 hover:text-white transition-colors shrink-0"
          >
            <FiX className="w-4 h-4" />
          </motion.button>
        )}
      </header>

      <div className={`px-5 py-5 ${bodyClassName}`}>
        {children}
      </div>

      {footer && (
        <footer className="px-5 py-3.5 flex items-center gap-2.5 justify-end border-t border-[#2c2e33] bg-[#141517] rounded-b-[12px] shrink-0">
          {footer}
        </footer>
      )}
    </div>
  );
}
