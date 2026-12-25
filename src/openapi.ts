/**
 * OpenAPI 3.1 description of every HTTP route the service exposes.
 * Served at /api/docs (Swagger UI) and /api/openapi.json (raw document).
 */

const errorRef = { $ref: '#/components/schemas/Error' };

const err = (description: string) => ({
  description,
  content: { 'application/json': { schema: errorRef } },
});

const ok = (description = 'OK', schema: Record<string, unknown> = { type: 'object' }) => ({
  description,
  content: { 'application/json': { schema } },
});

const body = (schema: Record<string, unknown>) => ({
  required: true,
  content: { 'application/json': { schema } },
});

const pathParam = (name: string, description: string) => ({
  name,
  in: 'path',
  required: true,
  schema: { type: 'string' },
  description,
});

const bearer = [{ bearerAuth: [] }];

const hallSchema = {
  type: 'object',
  properties: {
    id: { type: 'string' },
    tenantId: { type: 'string' },
    name: { type: 'string' },
    slug: { type: 'string' },
    description: { type: 'string' },
    city: { type: 'string' },
    address: { type: 'string' },
    capacity: { type: 'integer' },
    basePriceCents: { type: 'integer' },
    status: { type: 'string', enum: ['draft', 'published', 'hidden'] },
    amenities: { type: 'array', items: { type: 'string' } },
  },
};

const bookingSchema = {
  type: 'object',
  properties: {
    id: { type: 'string' },
    tenantId: { type: 'string' },
    hallId: { type: 'string' },
    customerId: { type: 'string' },
    eventDate: { type: 'string', format: 'date-time' },
    guestCount: { type: 'integer' },
    totalCents: { type: 'integer' },
    status: { type: 'string', enum: ['pending', 'confirmed', 'cancelled', 'completed'] },
    source: { type: 'string', enum: ['public', 'dashboard'] },
  },
};

const hallCreateBody = {
  type: 'object',
  required: ['name', 'city', 'capacity', 'basePriceCents'],
  properties: {
    name: { type: 'string' },
    slug: { type: 'string', description: 'Optional; derived from the name when omitted' },
    description: { type: 'string' },
    city: { type: 'string' },
    address: { type: 'string' },
    capacity: { type: 'integer', minimum: 1 },
    basePriceCents: { type: 'integer', minimum: 0 },
    status: { type: 'string', enum: ['draft', 'published', 'hidden'] },
    amenities: { type: 'array', items: { type: 'string' } },
  },
};

export const openApiDocument = {
  openapi: '3.1.0',
  info: {
    title: 'Wedding Hall SaaS API',
    version: '1.0.0',
    description:
      'Multi-tenant SaaS for wedding hall businesses. Tenant-owned data is only reachable through ' +
      '/api/tenants/{tenantId}/** and is scoped server-side: a resource id belonging to another tenant ' +
      'always answers 404. Authenticate with POST /api/auth/login and send `Authorization: Bearer <token>`.',
  },
  servers: [{ url: '/', description: 'This server' }],
  tags: [
    { name: 'Auth', description: 'Accounts, sessions, employee invites' },
    { name: 'Public', description: 'Cross-tenant catalogue and customer bookings (no tenant context)' },
    { name: 'Tenant', description: 'Tenant-scoped management API (RBAC + plan gates)' },
    { name: 'Admin', description: 'Platform super admin' },
  ],
  components: {
    securitySchemes: {
      bearerAuth: { type: 'http', scheme: 'bearer', bearerFormat: 'JWT' },
    },
    schemas: {
      Error: {
        type: 'object',
        properties: {
          error: {
            type: 'object',
            properties: {
              code: { type: 'string' },
              message: { type: 'string' },
              details: {},
            },
          },
        },
      },
      User: {
        type: 'object',
        properties: {
          id: { type: 'string' },
          email: { type: 'string' },
          name: { type: 'string' },
          phone: { type: 'string', nullable: true },
          isPlatformAdmin: { type: 'boolean' },
        },
      },
      Membership: {
        type: 'object',
        properties: {
          tenantId: { type: 'string' },
          tenantName: { type: 'string' },
          role: { type: 'string', enum: ['tenant_owner', 'tenant_manager', 'tenant_staff'] },
          status: { type: 'string' },
        },
      },
      Entitlements: {
        type: 'object',
        properties: {
          planCode: { type: 'string' },
          planName: { type: 'string' },
          subscriptionStatus: { type: 'string' },
          period: { type: 'string', nullable: true },
          features: { type: 'array', items: { type: 'string' } },
          maxHalls: { type: 'integer' },
          maxEmployees: { type: 'integer' },
          currentPeriodEnd: { type: 'string', format: 'date-time', nullable: true },
          isLive: { type: 'boolean' },
          isPubliclyLive: { type: 'boolean' },
        },
      },
      Hall: hallSchema,
      Package: {
        type: 'object',
        properties: {
          id: { type: 'string' },
          hallId: { type: 'string' },
          name: { type: 'string' },
          priceCents: { type: 'integer' },
          guestCapacity: { type: 'integer', nullable: true },
          inclusions: { type: 'array', items: { type: 'string' } },
          active: { type: 'boolean' },
        },
      },
      Service: {
        type: 'object',
        properties: {
          id: { type: 'string' },
          hallId: { type: 'string', nullable: true },
          name: { type: 'string' },
          priceCents: { type: 'integer' },
          unit: { type: 'string', enum: ['per_event', 'per_guest', 'per_hour'] },
        },
      },
      Offer: {
        type: 'object',
        properties: {
          id: { type: 'string' },
          hallId: { type: 'string', nullable: true },
          title: { type: 'string' },
          discountPercent: { type: 'integer' },
          startsAt: { type: 'string', format: 'date-time' },
          endsAt: { type: 'string', format: 'date-time' },
          active: { type: 'boolean' },
        },
      },
      Booking: bookingSchema,
      Customer: {
        type: 'object',
        properties: {
          id: { type: 'string' },
          name: { type: 'string' },
          email: { type: 'string' },
          phone: { type: 'string', nullable: true },
          notes: { type: 'string' },
        },
      },
      Plan: {
        type: 'object',
        properties: {
          code: { type: 'string' },
          name: { type: 'string' },
          monthlyPriceCents: { type: 'integer' },
          annualPriceCents: { type: 'integer' },
          trialDays: { type: 'integer' },
          features: { type: 'array', items: { type: 'string' } },
          maxHalls: { type: 'integer' },
          maxEmployees: { type: 'integer' },
        },
      },
    },
  },
  paths: {
    /* ------------------------------------------------------------- auth */
    '/api/auth/register': {
      post: {
        tags: ['Auth'],
        summary: 'Create a customer account',
        requestBody: body({
          type: 'object',
          required: ['name', 'email', 'password'],
          properties: {
            name: { type: 'string' },
            email: { type: 'string', format: 'email' },
            password: { type: 'string', minLength: 8 },
            phone: { type: 'string' },
          },
        }),
        responses: {
          201: ok('Account created', {
            type: 'object',
            properties: {
              token: { type: 'string' },
              user: { $ref: '#/components/schemas/User' },
              memberships: { type: 'array', items: { $ref: '#/components/schemas/Membership' } },
            },
          }),
          409: err('Email already registered'),
          422: err('Validation error'),
        },
      },
    },
    '/api/auth/login': {
      post: {
        tags: ['Auth'],
        summary: 'Log in and receive a bearer token',
        requestBody: body({
          type: 'object',
          required: ['email', 'password'],
          properties: { email: { type: 'string' }, password: { type: 'string' } },
        }),
        responses: {
          200: ok('Session', {
            type: 'object',
            properties: {
              token: { type: 'string' },
              user: { $ref: '#/components/schemas/User' },
              memberships: { type: 'array', items: { $ref: '#/components/schemas/Membership' } },
            },
          }),
          401: err('Invalid credentials'),
        },
      },
    },
    '/api/auth/accept-invite': {
      post: {
        tags: ['Auth'],
        summary: 'Accept an employee invite and join a tenant',
        requestBody: body({
          type: 'object',
          required: ['token', 'password'],
          properties: {
            token: { type: 'string' },
            password: { type: 'string', minLength: 8 },
            name: { type: 'string' },
          },
        }),
        responses: { 201: ok('Joined'), 404: err('Invite not found'), 422: err('Expired invite') },
      },
    },
    '/api/auth/me': {
      get: {
        tags: ['Auth'],
        summary: 'Current user with memberships and entitlements',
        security: bearer,
        responses: { 200: ok('Profile'), 401: err('Not authenticated') },
      },
    },
    /* ----------------------------------------------------------- public */
    '/api/public/halls': {
      get: {
        tags: ['Public'],
        summary: 'Browse published halls across every approved tenant',
        parameters: [
          { name: 'city', in: 'query', schema: { type: 'string' } },
          { name: 'minCapacity', in: 'query', schema: { type: 'integer' } },
          { name: 'date', in: 'query', schema: { type: 'string', format: 'date' }, description: 'Only halls free on this date' },
          { name: 'q', in: 'query', schema: { type: 'string' } },
          { name: 'page', in: 'query', schema: { type: 'integer', default: 1 } },
          { name: 'pageSize', in: 'query', schema: { type: 'integer', default: 12 } },
        ],
        responses: {
          200: ok('Paginated halls', {
            type: 'object',
            properties: {
              items: { type: 'array', items: { $ref: '#/components/schemas/Hall' } },
              total: { type: 'integer' },
              page: { type: 'integer' },
              pageSize: { type: 'integer' },
            },
          }),
        },
      },
    },
    '/api/public/halls/{hallId}': {
      get: {
        tags: ['Public'],
        summary: 'Public hall detail (packages, services, live offers)',
        parameters: [pathParam('hallId', 'Hall id')],
        responses: { 200: ok('Hall', { $ref: '#/components/schemas/Hall' }), 404: err('Not found or not public') },
      },
    },
    '/api/public/plans': {
      get: {
        tags: ['Public'],
        summary: 'Public subscription plans',
        responses: { 200: ok('Plans') },
      },
    },
    '/api/public/bookings': {
      post: {
        tags: ['Public'],
        summary: 'Book a hall as a customer (tenant is derived from the hall)',
        security: bearer,
        requestBody: body({
          type: 'object',
          required: ['hallId', 'eventDate', 'guestCount'],
          properties: {
            hallId: { type: 'string' },
            packageId: { type: 'string', nullable: true },
            eventDate: { type: 'string', format: 'date-time' },
            guestCount: { type: 'integer' },
            notes: { type: 'string' },
            customerName: { type: 'string' },
            customerEmail: { type: 'string' },
            customerPhone: { type: 'string' },
          },
        }),
        responses: {
          201: ok('Booking created', { $ref: '#/components/schemas/Booking' }),
          402: err('Plan does not allow online booking'),
          403: err('Tenant is not accepting bookings'),
          404: err('Hall not found'),
          409: err('Date already booked'),
        },
      },
    },
    /* ----------------------------------------------------------- tenant */
    '/api/me/bookings': {
      get: {
        tags: ['Account'],
        summary: 'The signed-in customer\'s own bookings, across every business',
        security: bearer,
        responses: { 200: ok('Own bookings'), 401: err('Not signed in') },
      },
    },
    '/api/tenants': {
      get: {
        tags: ['Tenant'],
        summary: "Tenants the caller belongs to (with role and plan)",
        security: bearer,
        responses: { 200: ok('Memberships'), 401: err('Not authenticated') },
      },
    },
    '/api/tenants/{tenantId}': {
      get: {
        tags: ['Tenant'],
        summary: 'Tenant profile, caller role, permissions and entitlements',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id')],
        responses: { 200: ok('Tenant'), 403: err('Not a member'), 404: err('Tenant not found') },
      },
      patch: {
        tags: ['Tenant'],
        summary: 'Update business profile (tenant:update)',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id')],
        requestBody: body({
          type: 'object',
          properties: {
            name: { type: 'string' },
            contactEmail: { type: 'string' },
            contactPhone: { type: 'string', nullable: true },
            city: { type: 'string', nullable: true },
          },
        }),
        responses: { 200: ok('Updated'), 403: err('Missing permission') },
      },
    },
    '/api/tenants/{tenantId}/settings': {
      patch: {
        tags: ['Tenant'],
        summary: 'Update branding and settings (branding needs custom_branding)',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id')],
        requestBody: body({
          type: 'object',
          properties: {
            branding: {
              type: 'object',
              properties: {
                primaryColor: { type: 'string' },
                logoUrl: { type: 'string', nullable: true },
                tagline: { type: 'string' },
              },
            },
            settings: { type: 'object' },
          },
        }),
        responses: { 200: ok('Updated'), 402: err('Branding not in plan'), 403: err('Missing permission') },
      },
    },
    '/api/tenants/{tenantId}/entitlements': {
      get: {
        tags: ['Tenant'],
        summary: 'Effective plan, features and limits',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id')],
        responses: { 200: ok('Entitlements', { $ref: '#/components/schemas/Entitlements' }) },
      },
    },
    '/api/tenants/{tenantId}/audit': {
      get: {
        tags: ['Tenant'],
        summary: 'Recent audit events for this tenant',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id')],
        responses: { 200: ok('Events'), 403: err('Missing permission') },
      },
    },
    '/api/tenants/{tenantId}/halls': {
      get: {
        tags: ['Tenant'],
        summary: 'List this tenant\'s halls (hall:read)',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id'), { name: 'status', in: 'query', schema: { type: 'string' } }],
        responses: { 200: ok('Halls') },
      },
      post: {
        tags: ['Tenant'],
        summary: 'Create a hall (hall:create, plan maxHalls + multi_hall)',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id')],
        requestBody: body(hallCreateBody),
        responses: {
          201: ok('Created', { $ref: '#/components/schemas/Hall' }),
          402: err('Plan hall limit reached'),
          403: err('Missing permission'),
          409: err('Slug taken'),
        },
      },
    },
    '/api/tenants/{tenantId}/halls/{hallId}': {
      get: {
        tags: ['Tenant'],
        summary: 'Get one hall (404 if it belongs to another tenant)',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id'), pathParam('hallId', 'Hall id')],
        responses: { 200: ok('Hall', { $ref: '#/components/schemas/Hall' }), 404: err('Not found in this tenant') },
      },
      patch: {
        tags: ['Tenant'],
        summary: 'Update a hall (hall:update)',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id'), pathParam('hallId', 'Hall id')],
        requestBody: body(hallCreateBody),
        responses: { 200: ok('Updated'), 404: err('Not found in this tenant') },
      },
      delete: {
        tags: ['Tenant'],
        summary: 'Delete a hall (hall:delete)',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id'), pathParam('hallId', 'Hall id')],
        responses: { 204: { description: 'Deleted' }, 404: err('Not found in this tenant') },
      },
    },
    '/api/tenants/{tenantId}/halls/{hallId}/publish': {
      post: {
        tags: ['Tenant'],
        summary: 'Publish or hide a hall (hall:publish + public_listing)',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id'), pathParam('hallId', 'Hall id')],
        requestBody: body({
          type: 'object',
          properties: { status: { type: 'string', enum: ['draft', 'published', 'hidden'] } },
        }),
        responses: { 200: ok('Updated'), 402: err('public_listing not in plan') },
      },
    },
    '/api/tenants/{tenantId}/packages': {
      get: {
        tags: ['Tenant'],
        summary: 'List packages (package:read)',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id'), { name: 'hallId', in: 'query', schema: { type: 'string' } }],
        responses: { 200: ok('Packages') },
      },
      post: {
        tags: ['Tenant'],
        summary: 'Create a package (package:write)',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id')],
        requestBody: body({
          type: 'object',
          required: ['hallId', 'name', 'priceCents'],
          properties: {
            hallId: { type: 'string' },
            name: { type: 'string' },
            priceCents: { type: 'integer' },
            guestCapacity: { type: 'integer', nullable: true },
            inclusions: { type: 'array', items: { type: 'string' } },
            active: { type: 'boolean' },
          },
        }),
        responses: { 201: ok('Created', { $ref: '#/components/schemas/Package' }) },
      },
    },
    '/api/tenants/{tenantId}/packages/{packageId}': {
      get: {
        tags: ['Tenant'],
        summary: 'Get a package (404 if it belongs to another tenant)',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id'), pathParam('packageId', 'Package id')],
        responses: { 200: ok('Package', { $ref: '#/components/schemas/Package' }), 404: err('Not found in this tenant') },
      },
      patch: {
        tags: ['Tenant'],
        summary: 'Update a package (package:write)',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id'), pathParam('packageId', 'Package id')],
        requestBody: body({ type: 'object' }),
        responses: { 200: ok('Updated'), 404: err('Not found in this tenant') },
      },
      delete: {
        tags: ['Tenant'],
        summary: 'Delete a package (package:write)',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id'), pathParam('packageId', 'Package id')],
        responses: { 204: { description: 'Deleted' }, 404: err('Not found in this tenant') },
      },
    },
    '/api/tenants/{tenantId}/services': {
      get: {
        tags: ['Tenant'],
        summary: 'List services (service:read)',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id'), { name: 'hallId', in: 'query', schema: { type: 'string' } }],
        responses: { 200: ok('Services') },
      },
      post: {
        tags: ['Tenant'],
        summary: 'Create a service (service:write)',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id')],
        requestBody: body({
          type: 'object',
          required: ['name', 'priceCents'],
          properties: {
            hallId: { type: 'string', nullable: true },
            name: { type: 'string' },
            priceCents: { type: 'integer' },
            unit: { type: 'string', enum: ['per_event', 'per_guest', 'per_hour'] },
          },
        }),
        responses: { 201: ok('Created', { $ref: '#/components/schemas/Service' }) },
      },
    },
    '/api/tenants/{tenantId}/services/{serviceId}': {
      get: {
        tags: ['Tenant'],
        summary: 'Get a service (404 if it belongs to another tenant)',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id'), pathParam('serviceId', 'Service id')],
        responses: { 200: ok('Service', { $ref: '#/components/schemas/Service' }), 404: err('Not found in this tenant') },
      },
      patch: {
        tags: ['Tenant'],
        summary: 'Update a service (service:write)',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id'), pathParam('serviceId', 'Service id')],
        requestBody: body({ type: 'object' }),
        responses: { 200: ok('Updated') },
      },
      delete: {
        tags: ['Tenant'],
        summary: 'Delete a service (service:write)',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id'), pathParam('serviceId', 'Service id')],
        responses: { 204: { description: 'Deleted' } },
      },
    },
    '/api/tenants/{tenantId}/offers': {
      get: {
        tags: ['Tenant'],
        summary: 'List offers (offer:read)',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id')],
        responses: { 200: ok('Offers') },
      },
      post: {
        tags: ['Tenant'],
        summary: 'Create an offer (offer:write + offers feature)',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id')],
        requestBody: body({
          type: 'object',
          required: ['title', 'discountPercent', 'startsAt', 'endsAt'],
          properties: {
            hallId: { type: 'string', nullable: true },
            title: { type: 'string' },
            discountPercent: { type: 'integer', maximum: 90 },
            startsAt: { type: 'string', format: 'date-time' },
            endsAt: { type: 'string', format: 'date-time' },
          },
        }),
        responses: { 201: ok('Created', { $ref: '#/components/schemas/Offer' }), 402: err('offers not in plan') },
      },
    },
    '/api/tenants/{tenantId}/offers/{offerId}': {
      get: {
        tags: ['Tenant'],
        summary: 'Get an offer (404 if it belongs to another tenant)',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id'), pathParam('offerId', 'Offer id')],
        responses: { 200: ok('Offer', { $ref: '#/components/schemas/Offer' }), 404: err('Not found in this tenant') },
      },
      patch: {
        tags: ['Tenant'],
        summary: 'Update an offer (offer:write + offers)',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id'), pathParam('offerId', 'Offer id')],
        requestBody: body({ type: 'object' }),
        responses: { 200: ok('Updated') },
      },
      delete: {
        tags: ['Tenant'],
        summary: 'Delete an offer (offer:write + offers)',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id'), pathParam('offerId', 'Offer id')],
        responses: { 204: { description: 'Deleted' } },
      },
    },
    '/api/tenants/{tenantId}/bookings': {
      get: {
        tags: ['Tenant'],
        summary: 'List bookings (booking:read)',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id'), { name: 'status', in: 'query', schema: { type: 'string' } }],
        responses: { 200: ok('Bookings') },
      },
      post: {
        tags: ['Tenant'],
        summary: 'Create a booking from the dashboard (booking:create)',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id')],
        requestBody: body({
          type: 'object',
          required: ['hallId', 'eventDate', 'guestCount'],
          properties: {
            hallId: { type: 'string' },
            packageId: { type: 'string', nullable: true },
            eventDate: { type: 'string', format: 'date-time' },
            guestCount: { type: 'integer' },
            customerName: { type: 'string' },
            customerEmail: { type: 'string' },
            customerPhone: { type: 'string' },
          },
        }),
        responses: { 201: ok('Created', { $ref: '#/components/schemas/Booking' }), 409: err('Date already booked') },
      },
    },
    '/api/tenants/{tenantId}/bookings/{bookingId}': {
      get: {
        tags: ['Tenant'],
        summary: 'Get a booking (404 if it belongs to another tenant)',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id'), pathParam('bookingId', 'Booking id')],
        responses: { 200: ok('Booking', { $ref: '#/components/schemas/Booking' }), 404: err('Not found in this tenant') },
      },
    },
    '/api/tenants/{tenantId}/bookings/{bookingId}/status': {
      patch: {
        tags: ['Tenant'],
        summary: 'Change booking status (booking:update, booking:cancel for cancellations)',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id'), pathParam('bookingId', 'Booking id')],
        requestBody: body({
          type: 'object',
          required: ['status'],
          properties: { status: { type: 'string', enum: ['pending', 'confirmed', 'cancelled', 'completed'] } },
        }),
        responses: { 200: ok('Updated'), 403: err('Missing permission'), 409: err('Invalid transition') },
      },
    },
    '/api/tenants/{tenantId}/customers': {
      get: {
        tags: ['Tenant'],
        summary: 'List this tenant\'s customers (customer:read)',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id')],
        responses: { 200: ok('Customers') },
      },
      post: {
        tags: ['Tenant'],
        summary: 'Create a customer record (customer:write)',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id')],
        requestBody: body({
          type: 'object',
          required: ['name', 'email'],
          properties: {
            name: { type: 'string' },
            email: { type: 'string' },
            phone: { type: 'string', nullable: true },
            notes: { type: 'string' },
          },
        }),
        responses: { 201: ok('Created', { $ref: '#/components/schemas/Customer' }) },
      },
    },
    '/api/tenants/{tenantId}/customers/{customerId}': {
      patch: {
        tags: ['Tenant'],
        summary: 'Update a customer (customer:write)',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id'), pathParam('customerId', 'Customer id')],
        requestBody: body({ type: 'object' }),
        responses: { 200: ok('Updated') },
      },
    },
    '/api/tenants/{tenantId}/members': {
      get: {
        tags: ['Tenant'],
        summary: 'Employees and pending invites (tenant:read)',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id')],
        responses: { 200: ok('Members') },
      },
    },
    '/api/tenants/{tenantId}/members/invite': {
      post: {
        tags: ['Tenant'],
        summary: 'Invite an employee (tenant:manage_members + staff_accounts)',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id')],
        requestBody: body({
          type: 'object',
          required: ['email', 'role'],
          properties: {
            email: { type: 'string' },
            role: { type: 'string', enum: ['tenant_manager', 'tenant_staff'] },
          },
        }),
        responses: {
          201: ok('Invite created'),
          402: err('Seat limit or staff_accounts not in plan'),
          403: err('Missing permission'),
        },
      },
    },
    '/api/tenants/{tenantId}/members/{memberId}': {
      patch: {
        tags: ['Tenant'],
        summary: 'Change a member role or status (tenant:manage_members)',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id'), pathParam('memberId', 'Membership id')],
        requestBody: body({
          type: 'object',
          required: ['role'],
          properties: {
            role: { type: 'string', enum: ['tenant_owner', 'tenant_manager', 'tenant_staff'] },
            status: { type: 'string', enum: ['active', 'disabled'] },
          },
        }),
        responses: { 200: ok('Updated'), 403: err('Owner role is immutable') },
      },
      delete: {
        tags: ['Tenant'],
        summary: 'Remove a member (tenant:manage_members)',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id'), pathParam('memberId', 'Membership id')],
        responses: { 204: { description: 'Removed' }, 403: err('Owner cannot be removed') },
      },
    },
    '/api/tenants/{tenantId}/analytics': {
      get: {
        tags: ['Tenant'],
        summary: 'Tenant analytics (analytics:read + analytics feature)',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id')],
        responses: { 200: ok('Analytics'), 402: err('analytics not in plan') },
      },
    },
    /* ------------------------------------------------------------ admin */
    '/api/admin/tenants': {
      get: {
        tags: ['Admin'],
        summary: 'All tenants with plan, status and counts',
        security: bearer,
        parameters: [{ name: 'status', in: 'query', schema: { type: 'string' } }],
        responses: { 200: ok('Tenants'), 403: err('Platform admin only') },
      },
    },
    '/api/admin/tenants/{tenantId}': {
      get: {
        tags: ['Admin'],
        summary: 'Tenant detail: billing, members, halls, recent bookings',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id')],
        responses: { 200: ok('Tenant detail'), 404: err('Not found') },
      },
    },
    '/api/admin/tenants/{tenantId}/{action}': {
      post: {
        tags: ['Admin'],
        summary: 'Approve / reject / suspend / activate a tenant',
        description: 'action = approve | reject | suspend | activate',
        security: bearer,
        parameters: [
          pathParam('tenantId', 'Tenant id'),
          { name: 'action', in: 'path', required: true, schema: { type: 'string', enum: ['approve', 'reject', 'suspend', 'activate'] } },
        ],
        responses: { 200: ok('Status changed'), 422: err('Unknown action') },
      },
    },
    '/api/admin/tenants/{tenantId}/commission': {
      patch: {
        tags: ['Admin'],
        summary: 'Set the platform commission rate for a tenant',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id')],
        requestBody: body({
          type: 'object',
          required: ['commissionRate'],
          properties: { commissionRate: { type: 'number', minimum: 0, maximum: 0.5 } },
        }),
        responses: { 200: ok('Updated') },
      },
    },
    '/api/admin/tenants/{tenantId}/subscription': {
      post: {
        tags: ['Admin'],
        summary: 'Move a tenant onto a plan (activate, renew, expire)',
        security: bearer,
        parameters: [pathParam('tenantId', 'Tenant id')],
        requestBody: body({
          type: 'object',
          required: ['planCode'],
          properties: {
            planCode: { type: 'string', enum: ['free_trial', 'basic', 'professional', 'enterprise'] },
            period: { type: 'string', enum: ['monthly', 'annual'] },
            status: { type: 'string', enum: ['trialing', 'active', 'past_due', 'expired', 'canceled'] },
          },
        }),
        responses: { 200: ok('Subscription updated'), 404: err('Tenant or plan not found') },
      },
    },
    '/api/admin/halls': {
      get: {
        tags: ['Admin'],
        summary: 'Every hall on the platform',
        security: bearer,
        responses: { 200: ok('Halls') },
      },
    },
    '/api/admin/bookings': {
      get: {
        tags: ['Admin'],
        summary: 'Every booking on the platform',
        security: bearer,
        responses: { 200: ok('Bookings') },
      },
    },
    '/api/admin/plans': {
      get: {
        tags: ['Admin'],
        summary: 'All plans including private ones',
        security: bearer,
        responses: { 200: ok('Plans') },
      },
      post: {
        tags: ['Admin'],
        summary: 'Create a plan',
        security: bearer,
        requestBody: body({
          type: 'object',
          required: ['code', 'name', 'monthlyPriceCents', 'annualPriceCents', 'features', 'maxHalls', 'maxEmployees'],
          properties: {
            code: { type: 'string' },
            name: { type: 'string' },
            monthlyPriceCents: { type: 'integer' },
            annualPriceCents: { type: 'integer' },
            trialDays: { type: 'integer' },
            features: { type: 'array', items: { type: 'string' } },
            maxHalls: { type: 'integer' },
            maxEmployees: { type: 'integer' },
          },
        }),
        responses: { 201: ok('Created', { $ref: '#/components/schemas/Plan' }) },
      },
    },
    '/api/admin/plans/{planId}': {
      patch: {
        tags: ['Admin'],
        summary: 'Update a plan (features, limits, prices)',
        security: bearer,
        parameters: [pathParam('planId', 'Plan id')],
        requestBody: body({ type: 'object' }),
        responses: { 200: ok('Updated') },
      },
    },
    '/api/admin/analytics': {
      get: {
        tags: ['Admin'],
        summary: 'Platform analytics: tenants, halls, bookings, GMV, commission, MRR per plan',
        security: bearer,
        responses: { 200: ok('Analytics') },
      },
    },
  },
} as const;
