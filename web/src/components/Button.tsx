import { useState, type ReactNode } from 'react';
import { motion, type HTMLMotionProps } from 'framer-motion';

type Variant = 'primary' | 'ghost' | 'danger' | 'subtle';

type Props = Omit<HTMLMotionProps<'button'>, 'onClick' | 'children'> & {
  variant?: Variant;
  loading?: boolean;
  loadingLabel?: string;
  onClick?: (e: React.MouseEvent<HTMLButtonElement>) => unknown | Promise<unknown>;
  children?: ReactNode;
};

// Maps each variant to its nex component class. The whole set re-themes from the
// single --nex-accent-rgb var, so a primary button is white-on-black by default.
const VARIANT_CLASS: Record<Variant, string> = {
  primary: 'nex-btn-primary',
  ghost:   'nex-btn',
  danger:  'nex-btn-danger',
  subtle:  'nex-btn-ghost',
};

export default function Button({
  variant = 'primary',
  className = '',
  loading: loadingProp,
  loadingLabel = 'Working…',
  onClick,
  children,
  disabled,
  ...rest
}: Props) {
  // Async onClick → auto busy/spinner until the promise settles.
  const [busy, setBusy] = useState(false);
  const isLoading = loadingProp ?? busy;
  const isDisabled = !!disabled || isLoading;

  const handleClick = async (e: React.MouseEvent<HTMLButtonElement>) => {
    if (!onClick || isDisabled) return;
    const result = onClick(e);
    if (result instanceof Promise) {
      setBusy(true);
      try { await result; } finally { setBusy(false); }
    }
  };

  return (
    <motion.button
      whileTap={isDisabled ? undefined : { scale: 0.97 }}
      transition={{ type: 'spring', stiffness: 600, damping: 30 }}
      {...rest}
      disabled={isDisabled}
      onClick={handleClick}
      className={[VARIANT_CLASS[variant], 'disabled:cursor-not-allowed', className].join(' ')}
    >
      {/* Render icon + label as direct flex children of the button so the
          button's `items-center gap-2` lays them out in a row. (Tailwind's
          preflight makes <svg> display:block, which would stack an icon above
          the text if they were wrapped in an inline <span> together.) */}
      {isLoading ? (
        <>
          <Spinner />
          {loadingLabel}
        </>
      ) : (
        children
      )}
    </motion.button>
  );
}

function Spinner() {
  return (
    <span
      className="inline-block w-3.5 h-3.5 rounded-full border-2 border-current border-t-transparent animate-spin"
      aria-hidden
    />
  );
}
