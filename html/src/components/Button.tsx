import { useState, type ButtonHTMLAttributes, type ReactNode } from 'react';

type Variant = 'primary' | 'ghost' | 'danger';

type Props = Omit<ButtonHTMLAttributes<HTMLButtonElement>, 'onClick'> & {
  variant?: Variant;
  loading?: boolean;
  loadingLabel?: string;
  onClick?: (e: React.MouseEvent<HTMLButtonElement>) => unknown | Promise<unknown>;
  children?: ReactNode;
};

const styles: Record<Variant, string> = {
  primary:
    'bg-white text-black hover:bg-ink-900 disabled:bg-white/30 disabled:text-black/40 ' +
    'shadow-[0_4px_14px_-4px_rgba(255,255,255,0.35)] hover:shadow-[0_6px_18px_-4px_rgba(255,255,255,0.55)]',
  ghost:
    'bg-transparent text-white border border-white/20 hover:bg-white/10 hover:border-white/40 ' +
    'disabled:opacity-40 disabled:hover:bg-transparent disabled:hover:border-white/20',
  danger:
    'bg-transparent text-white border border-white/40 hover:bg-white hover:text-black ' +
    'disabled:opacity-40 disabled:hover:bg-transparent disabled:hover:text-white',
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
  const [busy, setBusy] = useState(false);
  const isLoading = loadingProp ?? busy;
  const isDisabled = disabled || isLoading;

  const handleClick = async (e: React.MouseEvent<HTMLButtonElement>) => {
    if (!onClick || isDisabled) return;
    const result = onClick(e);
    if (result instanceof Promise) {
      setBusy(true);
      try { await result; } finally { setBusy(false); }
    }
  };

  return (
    <button
      {...rest}
      disabled={isDisabled}
      onClick={handleClick}
      className={[
        'inline-flex items-center justify-center gap-2',
        'px-4 py-2 rounded-md text-sm font-medium tracking-wide',
        'transition-all duration-150 ease-out',
        'active:scale-[0.97] focus-visible:ring-1 focus-visible:ring-white/70 focus-visible:ring-offset-2 focus-visible:ring-offset-ink-50',
        'disabled:cursor-not-allowed disabled:active:scale-100',
        styles[variant],
        className,
      ].join(' ')}
    >
      {isLoading && <Spinner />}
      <span>{isLoading ? loadingLabel : children}</span>
    </button>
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
