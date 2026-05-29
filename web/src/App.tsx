import { useEffect, useState } from 'react';
import { AnimatePresence, motion } from 'framer-motion';
import { fetchNui, onNuiMessage, type ForcedPlayer, type HudPosition, type NuiMessage } from './nui';
import { applyAccent } from './utils/theme';
import { panelVariants } from './utils/motion';
import { Aurora } from './components/Aurora';
import MedicDialog from './views/MedicDialog';
import EmsMenu from './views/EmsMenu';
import PatientHUD from './views/PatientHUD';
import AdminPanel from './views/AdminPanel';

type View = null | 'medic' | 'ems' | 'admin';
type Hud = { secondsLeft: number; secondsTotal: number; position: HudPosition };

export default function App() {
  const [view, setView] = useState<View>(null);

  const [title, setTitle] = useState('Crutch System');
  const [medicInfo, setMedicInfo] = useState<{ price: number; account: string; chargeMoney: boolean; duration: number } | null>(null);
  const [emsTargetId, setEmsTargetId] = useState<number | null>(null);
  const [adminPlayers, setAdminPlayers] = useState<ForcedPlayer[]>([]);

  // The patient HUD lives independently of the centered dialogs and is driven
  // by a steady stream of 'hud' messages from the Lua state ticker.
  const [hudActive, setHudActive] = useState(false);
  const [hud, setHud] = useState<Hud>({ secondsLeft: 0, secondsTotal: 0, position: 'bottom-left' });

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
          // AnimatePresence drives the scale/fade-out — just drop the view.
          setView(null);
          break;
        case 'hud': {
          setHud((prev) => ({
            secondsLeft:  msg.data.secondsLeft,
            secondsTotal: msg.data.secondsTotal,
            position:     msg.data.position ?? prev.position,
          }));
          setHudActive(msg.data.active);
          break;
        }
        case 'config':
          // Recolor the whole UI from the server's configured accent. Falls back
          // to the legacy `theme` key ('monochrome' → white-on-black default).
          applyAccent(msg.data.accent ?? msg.data.theme);
          break;
      }
    });

    const keyHandler = (e: KeyboardEvent) => {
      if (e.key === 'Escape' && view) fetchNui('close');
    };
    window.addEventListener('keydown', keyHandler);

    return () => {
      off();
      window.removeEventListener('keydown', keyHandler);
    };
  }, [view]);

  return (
    <div className="h-full w-full relative font-sans">
      {/* Patient HUD — fades/lifts in and out on its own timeline */}
      <AnimatePresence>
        {hudActive && (
          <PatientHUD
            key="hud"
            secondsLeft={hud.secondsLeft}
            secondsTotal={hud.secondsTotal}
            position={hud.position}
          />
        )}
      </AnimatePresence>

      {/* Centered dialog views — Aurora backdrop + spring-scaled panel */}
      <AnimatePresence>
        {view && (
          <motion.div
            key="overlay"
            className="absolute inset-0 flex items-center justify-center"
            initial={{ opacity: 0 }}
            animate={{ opacity: 1 }}
            exit={{ opacity: 0 }}
            transition={{ duration: 0.2, ease: 'easeOut' }}
          >
            <Aurora />
            <motion.div
              key={view}
              className="relative pointer-events-auto"
              variants={panelVariants}
              initial="hidden"
              animate="show"
              exit="exit"
            >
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
            </motion.div>
          </motion.div>
        )}
      </AnimatePresence>
    </div>
  );
}
