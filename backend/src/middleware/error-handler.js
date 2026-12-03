export function notFoundHandler(request, response) {
  response.status(404).json({
    error: {
      code: "NOT_FOUND",
      message: "The requested resource was not found.",
      requestId: request.id
    }
  });
}

export function errorHandler(error, request, response, _next) {
  request.log?.error({ err: error }, "Request failed");

  if (response.headersSent) {
    return;
  }

  const status = Number.isInteger(error.status) && error.status >= 400 && error.status < 500
    ? error.status
    : 500;

  response.status(status).json({
    error: {
      code: status === 500 ? "INTERNAL_ERROR" : "REQUEST_ERROR",
      message: status === 500 ? "An unexpected error occurred." : error.message,
      requestId: request.id
    }
  });
}
