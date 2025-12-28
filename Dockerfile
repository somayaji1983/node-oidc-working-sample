# =============================================================================
# Node.js OIDC Provider - Production Dockerfile
# =============================================================================
# Created with Opsera DevOps Best Practices
# - Multi-stage build for smaller images
# - Security hardening
# - Optimized for production
# =============================================================================

# -----------------------------------------------------------------------------
# Stage 1: Dependencies
# -----------------------------------------------------------------------------
FROM node:14-alpine AS dependencies

WORKDIR /app

# Copy package files
COPY package*.json ./

# Install production dependencies only
RUN npm ci --only=production --legacy-peer-deps 2>/dev/null || npm install --only=production

# -----------------------------------------------------------------------------
# Stage 2: Production
# -----------------------------------------------------------------------------
FROM node:14-alpine AS production

# Labels for container metadata
LABEL maintainer="Opsera DevOps"
LABEL version="1.0.0"
LABEL description="Node.js OIDC Provider"

# Create non-root user for security
RUN addgroup -g 1001 -S nodejs && \
    adduser -S oidc -u 1001

WORKDIR /app

# Copy dependencies from build stage
COPY --from=dependencies /app/node_modules ./node_modules

# Copy application source
COPY --chown=oidc:nodejs src ./src
COPY --chown=oidc:nodejs package*.json ./

# Set environment variables
ENV NODE_ENV=production
ENV PORT=3000

# Switch to non-root user
USER oidc

# Expose application port
EXPOSE 3000

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD node -e "require('http').get('http://localhost:3000/health', (r) => process.exit(r.statusCode === 200 ? 0 : 1))" || exit 1

# Start application
CMD ["node", "src/index.js"]
