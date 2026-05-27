import { useEffect, useState } from 'react';
import { fetchNui, onNuiMessage, type ForcedPlayer, type HudPosition, type NuiMessage } from './nui';
import MedicDialog from './views/MedicDialog';
import EmsMenu from './views/EmsMenu';
import PatientHUD from './views/PatientHUD';
import AdminPanel from './views/AdminPanel';

type View = null | 'medic' | 'ems' | 'admin';

type Hud = { active: boolean; secondsLeft: number; secondsTotal: number; position: HudPosition };

export default function App() {
  const [view, setView] = useState<View>(null);
  const [title, setTitle] = useState('Crutch System');
  const [medicInfo, setMedicInfo] = useState<{ price: number; account: string; chargeMoney: boolean; duration: number } | null>(null);
  const [emsTargetId, setEmsTargetId] = useState<number | null>(null);
  const [adminPlayers, setAdminPlayers] = useState<ForcedPlayer[]>([]);
  const [hud, setHud] = useState<Hud>({ active: false, secondsLeft: 0, secondsTotal: 0, position: 'bottom-left' });

  useEffect(() => {
    const off = onNuiMessage((msg: NuiMessage) => {
      switch (msg.action) {
        case 'show': {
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
          setView(null);
          setMedicInfo(null);
          setEmsTargetId(null);
          break;
        case 'hud':
          setHud((prev) => ({
            active:       msg.data.active,
            secondsLeft:  msg.data.secondsLeft,
            secondsTotal: msg.data.secondsTotal,
            position:     msg.data.position ?? prev.position,
          }));
          break;
      }
    });

    // ESC = close any modal view (HUD is persistent, doesn't close).
    const keyHandler = (e: KeyboardEvent) => {
      if (e.key === 'Escape' && view) {
        fetchNui('close');
      }
    };
    window.addEventListener('keydown', keyHandler);

    return () => {
      off();
      window.removeEventListener('keydown', keyHandler);
    };
  }, [view]);

  return (
    <div className="h-full w-full relative font-sans">
      {/* Patient HUD is always-on while active, lives outside any modal */}
      {hud.active && (
        <PatientHUD
          secondsLeft={hud.secondsLeft}
          secondsTotal={hud.secondsTotal}
          position={hud.position}
        />
      )}

      {view && (
        <div className="absolute inset-0 flex items-center justify-center pointer-events-none animate-fade-in">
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
