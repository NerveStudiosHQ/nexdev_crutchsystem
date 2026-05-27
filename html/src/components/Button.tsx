import type { ButtonHTMLAttributes } from 'react';

type Variant = 'primary' | 'ghost' | 'danger';

type Props = ButtonHTMLAttributes<HTMLButtonElement> & {
  variant?: Variant;
};

const styles: Record<Variant, string> = {
  primary:
    'bg-white text-black hover:bg-ink-900 active:bg-ink-800 disabled:bg-white/30 disabled:text-black/40',
  ghost:
    'bg-transparent text-white border border-white/20 hover:bg-white/10 active:bg-white/15',
  danger:
    'bg-white text-black border border-white hover:bg-black hover:text-white hover:border-white active:bg-black/80',
};

export default function Button({ variant = 'primary', className = '', ...rest }: Props) {
  return (
    <button
      {...rest}
      className={`px-4 py-2 rounded-md text-sm font-medium tracking-wide transition-colors duration-150 ${styles[variant]} ${className}`}
    />
  );
}
