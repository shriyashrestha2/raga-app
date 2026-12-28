import type { NextFunction, Request, Response } from "express";
import { Prisma } from "@prisma/client";

/**
 * Last-resort handler for anything a route throws. Without it Express replies
 * with an HTML page containing the stack trace, which the iOS app would show
 * verbatim in an alert. Known Prisma errors map to a meaningful status; the
 * rest are logged and reported generically.
 */
export function errorHandler(err: unknown, _req: Request, res: Response, next: NextFunction) {
  if (res.headersSent) return next(err);

  if (err instanceof Prisma.PrismaClientKnownRequestError) {
    switch (err.code) {
      case "P2025":
        return res.status(404).json({ error: "That item no longer exists." });
      case "P2002":
        return res.status(409).json({ error: "That value is already in use." });
      case "P2003":
        return res.status(409).json({ error: "That item is linked to something else that's missing or still in use." });
    }
  }

  // Errors raised by Express middleware (e.g. malformed JSON) carry a 4xx status.
  const status = (err as { status?: unknown } | null)?.status;
  if (typeof status === "number" && status >= 400 && status < 500) {
    return res.status(status).json({ error: "That request couldn't be read." });
  }

  console.error("Unhandled error", err);
  res.status(500).json({ error: "Something went wrong on the server. Try again." });
}
