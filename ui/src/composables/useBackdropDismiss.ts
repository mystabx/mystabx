/**
 * Close an overlay only when pointerdown and pointerup both land on the backdrop.
 * Prevents: select text inside dialog → drag outside → release on overlay → accidental close.
 */
export function useBackdropDismiss(onDismiss: () => void) {
  let startedOnBackdrop = false;

  function onPointerDown(e: PointerEvent) {
    startedOnBackdrop = e.target === e.currentTarget;
  }

  function onPointerUp(e: PointerEvent) {
    const endedOnBackdrop = e.target === e.currentTarget;
    if (startedOnBackdrop && endedOnBackdrop) onDismiss();
    startedOnBackdrop = false;
  }

  function onPointerCancel() {
    startedOnBackdrop = false;
  }

  return { onPointerDown, onPointerUp, onPointerCancel };
}
