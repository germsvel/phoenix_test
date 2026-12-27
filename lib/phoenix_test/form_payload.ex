defmodule PhoenixTest.FormPayload do
  @moduledoc false

  alias PhoenixTest.FormData

  def new(%FormData{} = form_data) do
    encode(FormData.to_list(form_data))
  end

  def for_static_submit(%FormData{} = form_data) do
    form_data
    |> FormData.to_list()
    |> Enum.map(fn {name, value} -> {normalize_newlines(name), normalize_newlines(value)} end)
    |> encode()
  end

  defp normalize_newlines(text), do: String.replace(text, ~r/\r\n|\r|\n/, "\r\n")

  defp encode(fields) do
    fields
    |> Enum.map_join("&", fn {key, value} ->
      "#{URI.encode_www_form(key)}=#{if(value, do: URI.encode_www_form(value))}"
    end)
    |> Plug.Conn.Query.decode()
  end

  def add_form_data(payload, %FormData{} = form_data) when is_map(payload) do
    add_form_data(payload, FormData.to_list(form_data))
  end

  def add_form_data(payload, form_data) when is_map(payload) and is_list(form_data) do
    Enum.reduce(form_data, payload, fn {name, value}, acc ->
      with_placeholder = Plug.Conn.Query.decode("#{URI.encode_www_form(name)}=placeholder")
      put_at_placeholder(acc, with_placeholder, value)
    end)
  end

  defp put_at_placeholder(_, "placeholder", value), do: value
  defp put_at_placeholder(list, ["placeholder"], value), do: (list || []) ++ [value]

  defp put_at_placeholder(map, with_placeholder, value) do
    map = map || %{}
    [{key, placeholder_value}] = Map.to_list(with_placeholder)
    Map.put(map, key, put_at_placeholder(map[key], placeholder_value, value))
  end
end
