import { useEffect, useRef, useState } from 'react';
import { fetchNui, onNuiMessage, type ForcedPlayer, type HudPosition, type NuiMessage } from './nui';
import MedicDialog from './views/MedicDialog';
import EmsMenu from './views/EmsMenu';
import PatientHUD from './views/PatientHUD';
import AdminPanel from './views/AdminPanel';

type View = null | 'medic' | 'ems' | 'admin';
type Hud = { active: boolean; secondsLeft: number; secondsTotal: number; position: HudPosition };

// Must match the fade-out animation duration in tailwind.config.js.
const EXIT_MS = 180;

export default function App() {
  const [view, setView] = useState<View>(null);
  const [exiting, setExiting] = useState(false);
  const exitTimer = useRef<ReturnType<typeof setTimeout> | null>(null);

  const [title, setTitle] = useState('Crutch System');
  const [medicInfo, setMedicInfo] = useState<{ price: number; account: string; chargeMoney: boolean; duration: number } | null>(null);
  const [emsTargetId, setEmsTargetId] = useState<number | null>(null);
  const [adminPlayers, setAdminPlayers] = useState<ForcedPlayer[]>([]);

  const [hudVisible, setHudVisible] = useState(false);
  const [hudExiting, setHudExiting] = useState(false);
  const hudExitTimer = useRef<ReturnType<typeof setTimeout> | null>(null);
  const [hud, setHud] = useState<Hud>({ active: false, secondsLeft: 0, secondsTotal: 0, position: 'bottom-left' });

  const beginExit = () => {
    if (!view || exiting) return;
    setExiting(true);
    if (exitTimer.current) clearTimeout(exitTimer.current);
    exitTimer.current = setTimeout(() => {
      setView(null);
      setMedicInfo(null);
      setEmsTargetId(null);
      setExiting(false);
    }, EXIT_MS);
  };

  useEffect(() => {
    const off = onNuiMessage((msg: NuiMessage) => {
      switch (msg.action) {
        case 'show': {
          // If a previous exit was queued, cancel it so we don't blank the new view.
          if (exitTimer.current) { clearTimeout(exitTimer.current); exitTimer.current = null; }
          setExiting(false);

          const payload = msg.data;
          setTitle(payload.title);
          if (payload.view === 'medic') {
            setMedicInfo(payload.info);
            setView('medic');
          } else if (payload.view === 'ems') {
            setEmsTargetId(payload.targetId);
            setView('ems');
          } else if (payload.view === 'admin') {
            setAdminPlayers(payload.players ?? []);
            setView('admin');
          }
          break;
        }
        case 'hide':
          beginExit();
          break;
        case 'hud': {
          const nextActive = msg.data.active;
          setHud((prev) => ({
            active:       nextActive,
            secondsLeft:  msg.data.secondsLeft,
            secondsTotal: msg.data.secondsTotal,
            position:     msg.data.position ?? prev.position,
          }));

          if (nextActive) {
            if (hudExitTimer.current) { clearTimeout(hudExitTimer.current); hudExitTimer.current = null; }
            setHudExiting(false);
            setHudVisible(true);
          } else if (hudVisible && !hudExiting) {
            setHudExiting(true);
            if (hudExitTimer.current) clearTimeout(hudExitTimer.current);
            hudExitTimer.current = setTimeout(() => {
              setHudVisible(false);
              setHudExiting(false);
            }, EXIT_MS);
          }
          break;
        }
      }
    });

    const keyHandler = (e: KeyboardEvent) => {
      if (e.key === 'Escape' && view && !exiting) fetchNui('close');
    };
    window.addEventListener('keydown', keyHandler);

    return () => {
      off();
      window.removeEventListener('keydown', keyHandler);
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [view, exiting, hudVisible, hudExiting]);

  // Clean up timers on unmount.
  useEffect(() => () => {
    if (exitTimer.current) clearTimeout(exitTimer.current);
    if (hudExitTimer.current) clearTimeout(hudExitTimer.current);
  }, []);

  return (
    <div className="h-full w-full relative font-sans">
      {hudVisible && (
        <div className={hudExiting ? 'animate-fade-out' : 'animate-fade-in'}>
          <PatientHUD
            secondsLeft={hud.secondsLeft}
            secondsTotal={hud.secondsTotal}
            position={hud.position}
          />
        </div>
      )}

      {view && (
        <div
          className={[
            'absolute inset-0 flex items-center justify-center pointer-events-none',
            exiting ? 'animate-fade-out' : 'animate-fade-in',
          ].join(' ')}
        >
          <div className="pointer-events-auto">
            {view === 'medic' && medicInfo && (
              <MedicDialog title={title} info={medicInfo} />
            )}
            {view === 'ems' && emsTargetId !== null && (
              <EmsMenu title={title} targetId={emsTargetId} />
            )}
            {view === 'admin' && (
              <AdminPanel
                title={title}
                players={adminPlayers}
                setPlayers={setAdminPlayers}
              />
            )}
          </div>
        </div>
      )}
    </div>
  );
}
