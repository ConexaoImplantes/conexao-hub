import React from 'react';

/** Cross-origin previews cannot be restyled internally; cover their pop-out control. */
export const MaterialEmbed = ({ className, style, sandbox, ...props }: React.IframeHTMLAttributes<HTMLIFrameElement>) => (
  <div className={`relative overflow-hidden ${className ?? ''}`} style={{ ...style, backgroundColor: 'var(--color-bg)' }}>
    <iframe
      {...props}
      className="w-full h-full border-0"
      sandbox={sandbox ?? 'allow-scripts allow-same-origin allow-forms allow-presentation'}
    />
    <div
      aria-hidden="true"
      className="absolute top-0 right-0 z-20 h-16 w-16 pointer-events-auto"
      style={{ backgroundColor: 'var(--color-bg)' }}
      onClick={(event) => event.stopPropagation()}
      onPointerDown={(event) => event.stopPropagation()}
    />
  </div>
);