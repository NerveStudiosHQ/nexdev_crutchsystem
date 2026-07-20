// FiveM NUI helpers. In a real game session, window.GetParentResourceName()
// is injected by FiveM. In the browser dev preview, we fall back to the
// resource name so the harness can be tested out-of-game.

export const resourceName = (): string => {
  // GetParentResourceName is injected by CEF in-game; the cast covers dev too.
  return (window as any).GetParentResourceName?.() ?? 'nexdev_crutchsystem';
};

export async function fetchNui<T = unknown>(action: string, data: Record<string, unknown> = {}): Promise<T> {
  try {
    const res = await fetch(`https://${resourceName()}/${action}`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json; charset=UTF-8' },
      body: JSON.stringify(data),
    });
    return (await res.json()) as T;
  } catch {
    // Browser preview — no Lua side to receive the message.
    return {} as T;
  }
}

export type NuiMessage =
  | { action: 'show'; data: ShowPayload }
  | { action: 'hide'; data: Record<string, never> }
  | { action: 'hud'; data: { active: boolean; secondsLeft: number; secondsTotal: number; position?: HudPosition } }
  | { action: 'config'; data: { theme: string; accent?: string; flows: Record<string, unknown>; currencySymbol: string } };

export type ShowPayload =
  | { view: 'medic'; title: string; info: { price: number; account: string; chargeMoney: boolean; duration: number } }
  | { view: 'ems'; title: string; targetId: number }
  | { view: 'admin'; title: string; players: ForcedPlayer[] };

export type HudPosition =
  | 'top' | 'right' | 'bottom' | 'left'
  | 'top-left' | 'top-right' | 'bottom-left' | 'bottom-right';

export type ForcedPlayer = {
  id: number;
  name: string;
  secondsLeft: number;
  sourceLabel?: string;
};

export function onNuiMessage(handler: (msg: NuiMessage) => void): () => void {
  const listener = (event: MessageEvent) => {
    const msg = event.data as NuiMessage;
    if (!msg || typeof msg.action !== 'string') return;
    handler(msg);
  };
  window.addEventListener('message', listener);
  return () => window.removeEventListener('message', listener);
}
