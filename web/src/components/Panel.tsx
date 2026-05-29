import type { ReactNode } from 'react';
import { motion } from 'framer-motion';
import { FiX } from 'react-icons/fi';
import { spring } from '../utils/motion';

type Props = {
  title: string;
  subtitle?: string;
  /** Themed accent tile rendered to the left of the title (e.g. an icon). */
  icon?: ReactNode;
  children: ReactNode;
  footer?: ReactNode;
  width?: string;
  /** Extra classes for the body wrapper (e.g. spacing). */
  bodyClassName?: string;
  /** Renders a spinning-X close button in the header when provided. */
  onClose?: () => void;
};

// Faux-glass surface with a luminous animated edge-light. The enter/exit spring
// is owned by the parent (App wraps each view in panelVariants), so this stays a
// pure presentational shell — its body staggers its children in.
export default function Panel({ title, subtitle, icon, children, footer, width = 'w-[440px]', bodyClassName = '', onClose }: Props) {
  return (
    <div className={`${width} nex-glass nex-edge-light relative rounded-nex-lg overflow-hidden`}>
      <header className="px-6 pt-5 pb-4 border-b border-nex-border flex items-start gap-3.5">
        {icon && (
          <motion.div
            initial={{ scale: 0.6, opacity: 0, rotate: -12 }}
            animate={{ scale: 1, opacity: 1, rotate: 0 }}
            transition={spring}
            className="w-10 h-10 rounded-[12px] bg-gradient-accent flex items-center justify-center shadow-glow-accent text-accent-fg shrink-0 text-lg"
          >
            {icon}
          </motion.div>
        )}
        <div className="flex-1 min-w-0 pt-0.5">
          <h1 className="text-[15px] font-bold text-nex-bright tracking-tight leading-tight">{title}</h1>
          {subtitle && <p className="text-[12px] text-nex-muted mt-1 leading-relaxed">{subtitle}</p>}
        </div>
        {onClose && (
          <motion.button
            whileHover={{ rotate: 90 }} whileTap={{ scale: 0.9 }} transition={spring}
            onClick={onClose} className="nex-btn-ghost p-2 -mr-1.5 -mt-0.5" title="Close (Esc)"
          >
            <FiX className="w-4 h-4" />
          </motion.button>
        )}
      </header>

      <div className={`px-6 py-5 ${bodyClassName}`}>
        {children}
      </div>

      {footer && (
        <footer className="px-6 py-4 bg-black/30 border-t border-nex-border flex items-center gap-3 justify-end">
          {footer}
        </footer>
      )}
    </div>
  );
}
