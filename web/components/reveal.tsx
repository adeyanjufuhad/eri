"use client";

import { useEffect, useRef, type ReactNode, type RefObject } from "react";

// Scroll reveal for the landing page (animate skill: marketing surfaces only, fire once). When the block comes into
// view it rises 14px and fades in; with `group`, its direct children do so one after another (60ms apart).
// Pure CSS transitions on opacity + transform (globals.css, [data-reveal]); this component only flips a class once.
// Hidden only when JS runs (html.js is set before paint), so nothing is lost without JavaScript.
// Never put it on elements GSAP already animates (the [data-*] targets in the pinned sections).

export function Reveal({
  children,
  as = "div",
  group = false,
  className,
}: {
  children: ReactNode;
  as?: "div" | "ol" | "ul" | "p";
  group?: boolean;
  className?: string;
}) {
  const ref = useRef<HTMLElement>(null);

  useEffect(() => {
    const el = ref.current;
    if (!el) return;
    const io = new IntersectionObserver(
      ([e]) => {
        if (!e.isIntersecting) return;
        el.classList.add("is-in");
        io.disconnect(); // once: re-animating on every scroll-by fights the reader
      },
      { rootMargin: "0px 0px -12% 0px" },
    );
    io.observe(el);
    return () => io.disconnect();
  }, []);

  const Tag = as as "div"; // one of div / ol / ul / p; typed as div for the ref
  return (
    <Tag ref={ref as RefObject<HTMLDivElement>} className={className} data-reveal={group ? "group" : ""}>
      {children}
    </Tag>
  );
}
